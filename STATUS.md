# STATUS — SpikeTranslator

**Última actualización:** 2026-06-03
**Fase actual:** Fase 0 (spike) — validada y consolidada. No es producto aún.

## Qué hace hoy

App nativa macOS que vive en la barra de menú (icono 🔤). Atajo global **⌥⌘T**:
captura la selección de la app activa por simulación de ⌘C, envía el texto a
Claude (modelo `claude-haiku-4-5`) y pega el resultado in-situ. Detecta idioma
automáticamente: ES→EN traduce, EN→EN corrige/mejora.

## Cobertura vs PRD

| Req | Descripción | Estado |
|-----|-------------|--------|
| RF1 | Atajo global configurable | 🟡 fijo (⌥⌘T), no configurable |
| RF2 | Captura de selección | ✅ vía portapapeles |
| RF3 | Detección de idioma | ✅ vía prompt al LLM |
| RF4 | Traducción ES⇄EN | ✅ |
| RF5 | Corrección ortográfica/gramatical | ✅ |
| RF6 | Popup flotante con preview | ❌ aplazado (modo instantáneo en su lugar) |
| RF7 | Reemplazar in-situ | ✅ |
| RF8 | App en barra de menú | ✅ |
| RF9 | API key segura (Keychain) | ✅ + lectura desde `~/.spiketranslator.env` |
| RF10 | Selector de tono | ❌ |
| RF11 | Variantes de resultado | ❌ |
| RF12 | Scratchpad sin selección | ❌ |
| RF13 | Modo instantáneo | ✅ (de facto, único modo hoy) |

## Estructura

```
.
├── PRD.md                      Visión, requisitos, roadmap
├── README.md                   Quick start
├── STATUS.md                   Este archivo
├── HANDOFF.md                  Próximos pasos y contexto para retomar
├── .env.example                Plantilla; el archivo real va en ~/.spiketranslator.env
├── .gitignore
└── spike/
    ├── Sources/main.swift      Todo el código (~400 líneas)
    ├── build.sh                Compila + instala en /Applications
    └── create-codesign-cert.sh Crea cert autofirmado (one-time setup)
```

## Estado operacional

- **Instalada en:** `/Applications/SpikeTranslator.app` (estable, fuera de Google Drive).
- **Firma:** certificado autofirmado `SpikeTranslator Dev` en el llavero `login`.
  Por eso el permiso de Accesibilidad **persiste entre rebuilds**.
- **API key:** se lee de `~/.spiketranslator.env` y se cachea en Keychain (service `com.valentina.spiketranslator`).
- **Logs:** `~/Library/Logs/SpikeTranslator.log` (timestamped, escribe en cada paso).
- **Autoarranque:** configurable manualmente en Ajustes ▸ General ▸ Login Items.

## Feedback al usuario

- **Mientras traduce:** icono de la barra de menú pasa de 🔤 → ⏳ → 🔤.
- **En error:** HUD flotante en la zona superior de la pantalla durante ~3.5s
  con el mensaje del error.
- **En éxito:** el texto se sustituye in-situ (esa ES la confirmación).

## Bugs y limitaciones conocidos

Ver [HANDOFF.md](HANDOFF.md) para la lista priorizada.

- **Selección vacía traduce el portapapeles previo.** Si pulsas ⌥⌘T sin nada
  seleccionado, la app toma el último contenido del portapapeles y lo traduce.
  Debería detectar "no hubo selección" y mostrar el HUD de error.
- **No hay onboarding.** Instalación en frío requiere conocer los pasos.
- **Sin preview** del resultado antes de aceptar (decisión consciente de aplazar RF6).
- **Sin streaming** del LLM — el usuario espera 1-3s sin texto parcial.
- **Sin tests** automatizados.
- **Hotkey ⌥⌘T no configurable** desde la app.
