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

1. Copia la plantilla de configuración y pon tu API key:
   ```
   cp .env.example .env
   # edita .env y pega tu key real (ANTHROPIC_API_KEY=sk-ant-...)
   ```
2. Compila y empaqueta la app:
   ```
   cd spike && ./build.sh
   ```
3. Abre `spike/build/SpikeTranslator.app` (o cópiala a `/Applications`).
4. Concede el permiso de **Accesibilidad** cuando macOS lo pida
   (Ajustes del Sistema → Privacidad y Seguridad → Accesibilidad).

## Uso

Selecciona texto en cualquier app y pulsa **⌥⌘T** (Option + Command + T).
El texto seleccionado se reemplaza por la versión traducida/corregida.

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
