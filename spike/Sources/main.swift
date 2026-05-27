import AppKit
import Carbon.HIToolbox
import Security

// =============================================================================
// SPIKE — Translator project, Fase 0
//
// Objetivo: validar el round-trip "capturar selección → transformar → reemplazar"
// en CUALQUIER app de macOS, usando un atajo global.
//
// Transformación de prueba: pasa el texto a MAYÚSCULAS (placeholder del LLM).
// Atajo: ⌥⌘T  (Option + Command + T)
// =============================================================================

// --- Almacenamiento seguro de la API key (Keychain) --------------------------
let KEYCHAIN_SERVICE = "com.valentina.spiketranslator"
let KEYCHAIN_ACCOUNT = "anthropic-api-key"

func saveKeyToKeychain(_ key: String) {
    guard let data = key.data(using: .utf8) else { return }
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: KEYCHAIN_SERVICE,
        kSecAttrAccount as String: KEYCHAIN_ACCOUNT,
    ]
    SecItemDelete(query as CFDictionary)            // borra la anterior si existía
    var addQuery = query
    addQuery[kSecValueData as String] = data
    SecItemAdd(addQuery as CFDictionary, nil)
}

func loadKeyFromKeychain() -> String? {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: KEYCHAIN_SERVICE,
        kSecAttrAccount as String: KEYCHAIN_ACCOUNT,
        kSecReturnData as String: true,
        kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var result: AnyObject?
    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
          let data = result as? Data,
          let str = String(data: data, encoding: .utf8) else { return nil }
    return str
}

// Lee la key de un archivo .env. Busca en varias ubicaciones, en orden.
// Formato del archivo:  ANTHROPIC_API_KEY=sk-ant-...
func loadKeyFromEnvFile() -> String? {
    let home = FileManager.default.homeDirectoryForCurrentUser
    let candidates: [URL] = [
        home.appendingPathComponent(".spiketranslator.env"),
    ]
    for url in candidates {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
        for rawLine in content.split(whereSeparator: { $0 == "\n" || $0 == "\r" }) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard line.hasPrefix("ANTHROPIC_API_KEY=") else { continue }
            let value = String(line.dropFirst("ANTHROPIC_API_KEY=".count))
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"' "))
            if !value.isEmpty && value != "PEGA_TU_KEY_AQUI" { return value }
        }
    }
    return nil
}

// --- Configuración de Claude -------------------------------------------------
// Modelos, de más barato a más caro: haiku ➝ sonnet ➝ opus
let CLAUDE_MODEL = "claude-haiku-4-5"   // el más barato; ideal mensajes cortos

// Resolución de la key, en orden:
//   1) variable de entorno (útil para probar desde Terminal)
//   2) archivo ~/.spiketranslator.env (persiste con doble clic)
//   3) Keychain (caché de arranques anteriores)
let apiKey: String = {
    if let env = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !env.isEmpty {
        saveKeyToKeychain(env)
        return env
    }
    if let fileKey = loadKeyFromEnvFile(), !fileKey.isEmpty {
        saveKeyToKeychain(fileKey)
        print("🔐 API key leída de ~/.spiketranslator.env")
        return fileKey
    }
    if let k = loadKeyFromKeychain(), !k.isEmpty { return k }
    return ""
}()

let SYSTEM_PROMPT = """
Eres un asistente de redacción bilingüe español/inglés integrado en el sistema.
Recibes un fragmento de texto del usuario y debes:
- Detectar el idioma.
- Si está en ESPAÑOL: tradúcelo a un INGLÉS natural, fluido y bien redactado, \
como lo escribiría un hablante nativo.
- Si está en INGLÉS: corrige ortografía y gramática y mejóralo para que suene \
natural y nativo, manteniéndolo en inglés.
- Conserva el tono y el registro del original (formal/casual), el significado, \
y el formato (saltos de línea, viñetas, mayúsculas iniciales).
- No agregues comillas, explicaciones ni comentarios.
Devuelve ÚNICAMENTE el texto resultante, nada más.
"""

// Llama a la API de Claude. Asíncrono: devuelve el resultado por completion.
func callClaude(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
    func fail(_ msg: String) {
        completion(.failure(NSError(domain: "spike", code: 1,
            userInfo: [NSLocalizedDescriptionKey: msg])))
    }
    guard !apiKey.isEmpty else {
        fail("Falta la variable de entorno ANTHROPIC_API_KEY."); return
    }

    var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
    req.httpMethod = "POST"
    req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
    req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
    req.setValue("application/json", forHTTPHeaderField: "content-type")
    let body: [String: Any] = [
        "model": CLAUDE_MODEL,
        "max_tokens": 2048,
        "system": SYSTEM_PROMPT,
        "messages": [["role": "user", "content": text]],
    ]
    req.httpBody = try? JSONSerialization.data(withJSONObject: body)

    URLSession.shared.dataTask(with: req) { data, _, error in
        if let error = error { completion(.failure(error)); return }
        guard let data = data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { fail("Respuesta no válida de la API."); return }

        if let apiError = json["error"] as? [String: Any],
           let msg = apiError["message"] as? String {
            fail("API: \(msg)"); return
        }
        if let content = json["content"] as? [[String: Any]],
           let first = content.first, let resultText = first["text"] as? String {
            completion(.success(resultText.trimmingCharacters(in: .whitespacesAndNewlines)))
        } else {
            fail("Sin contenido en la respuesta.")
        }
    }.resume()
}

// --- Simulación de teclas (⌘C / ⌘V) ------------------------------------------
// Requiere permiso de Accesibilidad para poder postear eventos a otras apps.
func sendKeyCombo(_ keyCode: CGKeyCode) {
    let source = CGEventSource(stateID: .combinedSessionState)
    let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
    let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
    down?.flags = .maskCommand
    up?.flags = .maskCommand
    down?.post(tap: .cgAnnotatedSessionEventTap)
    up?.post(tap: .cgAnnotatedSessionEventTap)
}

func sendCopy()  { sendKeyCombo(CGKeyCode(kVK_ANSI_C)) }
func sendPaste() { sendKeyCombo(CGKeyCode(kVK_ANSI_V)) }

// --- Núcleo del spike: capturar, transformar, reemplazar ---------------------
func runRoundTrip() {
    let pb = NSPasteboard.general

    // 1) Guardar el contenido actual del portapapeles para restaurarlo después.
    let saved = pb.string(forType: .string)

    // 2) Simular ⌘C y esperar a que la app activa actualice el portapapeles.
    let beforeCount = pb.changeCount
    sendCopy()

    // Esperamos a que el changeCount cambie (con timeout), sin bloquear el run loop.
    let deadline = Date().addingTimeInterval(0.5)
    while pb.changeCount == beforeCount && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.02))
    }

    guard let selected = pb.string(forType: .string), !selected.isEmpty else {
        print("⚠️  No se capturó texto seleccionado. ¿Había algo seleccionado?")
        if let saved = saved { pb.clearContents(); pb.setString(saved, forType: .string) }
        return
    }

    print("📋 Capturado (\(selected.count) chars): \(selected.prefix(80))")
    print("⏳ Llamando a Claude...")

    // 3) Llamar a Claude (asíncrono). Al volver, pegamos en el hilo principal.
    callClaude(selected) { result in
        DispatchQueue.main.async {
            switch result {
            case .success(let text):
                pasteResult(text, restoring: saved)
            case .failure(let err):
                print("❌ Error: \(err.localizedDescription)")
                // Restaurar el portapapeles original sin tocar la selección.
                if let saved = saved { pb.clearContents(); pb.setString(saved, forType: .string) }
            }
        }
    }
}

// Pone el resultado en el portapapeles, pega (⌘V) y restaura el portapapeles.
func pasteResult(_ result: String, restoring saved: String?) {
    let pb = NSPasteboard.general
    pb.clearContents()
    pb.setString(result, forType: .string)
    RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    sendPaste()
    print("✅ Reemplazado por: \(result.prefix(80))")
    if let saved = saved {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            pb.clearContents()
            pb.setString(saved, forType: .string)
        }
    }
}

// --- Registro del atajo global (Carbon) --------------------------------------
var hotKeyRef: EventHotKeyRef?

func registerHotKey() {
    let hotKeyID = EventHotKeyID(signature: OSType(0x54524e53 /* "TRNS" */), id: 1)
    var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                  eventKind: UInt32(kEventHotKeyPressed))

    InstallEventHandler(GetApplicationEventTarget(), { (_, _, _) -> OSStatus in
        DispatchQueue.main.async { runRoundTrip() }
        return noErr
    }, 1, &eventType, nil, nil)

    // ⌥⌘T  → modifiers: cmdKey + optionKey
    let modifiers = UInt32(cmdKey | optionKey)
    RegisterEventHotKey(UInt32(kVK_ANSI_T), modifiers, hotKeyID,
                        GetApplicationEventTarget(), 0, &hotKeyRef)
}

// --- App delegate ------------------------------------------------------------
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Comprobar permiso de Accesibilidad (lo pide si falta).
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(opts)

        // Icono en la barra de menú.
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.title = "🔤"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Spike Translator (⌥⌘T)", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Salir", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu

        registerHotKey()

        print("=====================================================")
        print(" Spike Translator activo.")
        print(" Accesibilidad concedida: \(trusted ? "SÍ ✅" : "NO ❌ (concédela y reinicia la app)")")
        print(" API key:                 \(apiKey.isEmpty ? "FALTA ❌" : "lista ✅")")
        print(" Selecciona texto en cualquier app y pulsa ⌥⌘T.")
        print("=====================================================")
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // sin icono en el Dock
app.run()
