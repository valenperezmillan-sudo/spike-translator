# HANDOFF — SpikeTranslator

Documento de continuidad: qué hay sobre la mesa, qué decidir, y qué hacer
después. Pensado para retomar en una sesión futura sin perder contexto.

Para el estado actual del proyecto ver [STATUS.md](STATUS.md).
Para la visión del producto ver [PRD.md](PRD.md).

---

## TODOs priorizados

### 1. Bug: selección vacía traduce el portapapeles previo
**Severidad:** media. **Esfuerzo:** bajo (~15 min).

Si pulsas ⌥⌘T sin texto seleccionado, hoy la app traduce lo último que tenías
en el portapapeles en lugar de avisar de "no hubo selección".

**Causa:** `spike/Sources/main.swift` (en `runRoundTrip`) usa el `changeCount`
del portapapeles como señal de que ⌘C respondió, pero si no responde (no hay
selección) caemos al timeout y `pb.string()` devuelve el contenido previo del
portapapeles igualmente.

**Fix sugerido:** si tras el timeout `pb.changeCount == beforeCount`, mostrar
el HUD "No hay texto seleccionado" y abortar — sin leer el portapapeles.

### 2. Decidir destino del popup flotante (RF6)
La decisión actual fue *aplazar*. Antes de invertir en Fase 1 conviene
revisitarla: ¿el modo instantáneo cubre el caso real de uso, o se necesita
preview/edición antes de pegar? Sin esto el roadmap del PRD pierde sentido.

### 3. Onboarding mínimo
Hoy la instalación requiere conocer pasos manuales (cert, .env, permisos).
Aceptable mientras seas la única usuaria. Si lo va a usar alguien más, hace
falta una primera ejecución guiada que verifique y abra Ajustes para el
permiso de Accesibilidad.

### 4. Selector de tono (RF10)
Trabajo serio de UI. Probablemente requiere RF6 (popup) primero — sin popup
no hay dónde elegir el tono.

### 5. Streaming del LLM
El PRD lo pide para latencia percibida (RF no-funcional). Implica cambiar
`URLSession.dataTask` por una request streaming y un buffer incremental.

---

## Setup en una máquina nueva

Si reinstalas el sistema o pasas a otro Mac:

```
# 1) Crea el certificado autofirmado (one-time):
cd spike && ./create-codesign-cert.sh

# 2) Crea el archivo de API key:
cp .env.example ~/.spiketranslator.env
# editar ~/.spiketranslator.env y pegar la key real

# 3) Compila e instala:
./build.sh

# 4) Concede el permiso de Accesibilidad cuando lo pida macOS:
open /Applications/SpikeTranslator.app
# (toggle SpikeTranslator en Ajustes ▸ Privacidad ▸ Accesibilidad)
pkill -x SpikeTranslator
open /Applications/SpikeTranslator.app

# 5) (Opcional) añadir a Login Items para autoarranque.
```

---

## Decisiones tomadas (log)

- **2026-05-26** — Stack: app nativa macOS (Swift), no extensión navegador.
- **2026-05-26** — Motor: Claude API (`claude-haiku-4-5`).
- **2026-06-03** — Aplazar popup flotante (RF6). El modo instantáneo es el
  modo principal hoy. Revisitarlo antes de Fase 1.
- **2026-06-03** — Firma con certificado autofirmado estable, no ad-hoc.
  Resuelve la pérdida del permiso de Accesibilidad entre rebuilds.
- **2026-06-03** — Instalación canónica en `/Applications`, no en Google Drive.
- **2026-06-03** — `~/.spiketranslator.env` es la única fuente de la API key
  para la app instalada. El `.env` en la raíz del proyecto se eliminó.

## Preguntas abiertas (del PRD)

1. **Distribución:** ¿App Store (con sandbox, que limita Accesibilidad) o
   firmada+notarizada fuera del Store?
2. **API key:** ¿cada usuario aporta la suya, o hay un backend propio con
   suscripción?
3. **macOS mínimo:** 13.0 declarado en Info.plist; sin probar en versiones
   anteriores.
4. **Sincronización** de preferencias/glosario entre dispositivos: pendiente.
5. **Nombre del producto:** "SpikeTranslator" es nombre de spike, no de producto.

## Riesgos vivos

- **API key en `~/.spiketranslator.env`:** texto plano en home, sin cifrar
  más allá de permisos de fichero. Aceptable para spike personal. Para
  producto: forzar Keychain como única fuente y borrar el .env tras leerlo.
- **Sin tests:** cambios en `main.swift` se validan a mano. OK para spike;
  riesgo a medida que crezca el código.
- **Certificado autofirmado caduca en 10 años (2036).** Cuando caduque hay
  que recrear y reconceder el permiso de Accesibilidad. No urgente.
