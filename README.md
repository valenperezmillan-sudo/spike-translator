# SpikeTranslator

Asistente de traducción y redacción para macOS. Desde **cualquier** app (Slack,
Mail, Google Docs, Notion…), seleccionas texto, pulsas un atajo global y lo
traduce/mejora al instante usando Claude.

- Escribes en **español** → lo convierte a inglés natural y pulido.
- Escribes en **inglés** → corrige ortografía/gramática y lo hace sonar nativo.

## Estado

Spike de validación (Fase 0) **funcionando**: captura de texto en cualquier app
vía portapapeles + atajo global, con traducción real vía Claude API. Ver
[PRD.md](PRD.md) para la visión completa del producto y el roadmap.

## Requisitos

- macOS 13+
- Swift (incluido en las Command Line Tools de Xcode)
- Una API key de Anthropic (https://console.anthropic.com)

## Configuración

1. Copia la plantilla de configuración a tu HOME (la app lee la key desde ahí):
   ```
   cp .env.example ~/.spiketranslator.env
   # edita ~/.spiketranslator.env y pega tu key real (ANTHROPIC_API_KEY=sk-ant-...)
   ```
2. Compila e instala la app (esto la pone en `/Applications`):
   ```
   cd spike && ./build.sh
   ```
3. Lánzala:
   ```
   open /Applications/SpikeTranslator.app
   ```
4. Concede el permiso de **Accesibilidad** cuando macOS lo pida
   (Ajustes del Sistema → Privacidad y Seguridad → Accesibilidad). Reinicia
   la app tras conceder el permiso.
5. *(Opcional)* Añade SpikeTranslator a **Ajustes ▸ General ▸ Login Items**
   para que arranque sola al iniciar sesión.

## Uso

Selecciona texto en cualquier app y pulsa **⌥⌘T** (Option + Command + T).
El texto seleccionado se reemplaza por la versión traducida/corregida.

Mientras procesa, el icono de la barra de menú cambia a ⏳. Si hay un error,
aparece un HUD flotante breve con el motivo.

## Logs y diagnóstico

Todo lo que hace la app se registra con timestamp en
`~/Library/Logs/SpikeTranslator.log`. Para verlo en vivo:

```
tail -f ~/Library/Logs/SpikeTranslator.log
```

Desde el menú del icono 🔤 puedes:
- **Probar ahora**: dispara el round-trip sin atajo (útil si ⌥⌘T no parece responder).
- **Abrir log** / **Mostrar log en Finder**.

## Si pierdes el permiso de Accesibilidad tras un rebuild

Pasa porque la firma ad-hoc cambia. Recipe:
```
pkill -x SpikeTranslator
tccutil reset Accessibility com.valentina.spiketranslator
open /Applications/SpikeTranslator.app
# concede el permiso cuando aparezca el diálogo, luego:
pkill -x SpikeTranslator
open /Applications/SpikeTranslator.app
```

## Estructura

```
.
├── PRD.md                 Documento de producto (visión, requisitos, roadmap)
├── spike/
│   ├── Sources/main.swift Código del spike
│   └── build.sh           Compila y empaqueta la .app
├── .env.example           Plantilla de configuración (sin secretos)
└── .gitignore
```

## Seguridad

La API key se lee de `.env` (ignorado por git) o del Keychain de macOS.
**Nunca** subas tu `.env` con la key real a un repositorio.
