# PRD — Asistente de Traducción y Redacción Global (macOS)

**Autor:** Valentina Perez
**Fecha:** 2026-05-26
**Estado:** Borrador v1
**Plataforma:** macOS (app nativa)

---

## 1. Resumen ejecutivo

Una app nativa de macOS que vive en la barra de menú y se activa con un atajo
de teclado global. Desde **cualquier** aplicación donde estés escribiendo
(Slack, Mail, Google Docs, Notion, navegador, etc.), seleccionas texto, pulsas
el atajo y aparece un popup flotante que:

1. **Detecta el idioma** (español o inglés) automáticamente.
2. **Traduce** ES⇄EN.
3. **Mejora la redacción** y corrige ortografía/gramática.
4. **Ajusta el tono** (formal / casual) según el contexto.
5. **Reemplaza el texto in-situ** o lo copia al portapapeles con un clic.

El motor de inteligencia es un **LLM (Claude API)**, que hace traducción +
corrección + mejora de estilo + ajuste de tono en una sola pasada.

---

## 2. Problema y motivación

Como hablante bilingüe que escribe a diario en español e inglés en muchas
herramientas distintas, hoy el flujo es fragmentado:

- Copiar texto → abrir DeepL/Google Translate/ChatGPT → pegar → traducir →
  copiar resultado → volver a la app → pegar. Mucha fricción.
- Las traducciones automáticas suenan robóticas y no ajustan tono.
- Al escribir en inglés (no nativo) quedan errores sutiles que un traductor
  no corrige.
- No hay una solución única que funcione **en todas las apps** del escritorio,
  no solo en el navegador.

**Objetivo:** eliminar el copia-pega entre herramientas. Traducir y pulir texto
sin salir de donde estás escribiendo.

---

## 3. Usuarios y casos de uso

**Usuario principal:** profesional bilingüe (ES nativo, EN fluido) que se
comunica en ambos idiomas en entornos de trabajo.

### Casos de uso (todos en alcance)

| # | Caso | Ejemplo | Acción esperada |
|---|------|---------|-----------------|
| UC1 | **Escribo en ES → enviar en EN** | Redacto un email cómodo en español | Traducir a inglés pulido y natural |
| UC2 | **Escribo en EN → mejorar/corregir** | Escribo en inglés como no-nativo | Corregir errores y que suene nativo |
| UC3 | **Recibo en EN → entender en ES** | Me llega un mensaje en inglés | Traducir a español claro |
| UC4 | **Ajustar tono** | Borrador informal para un email formal | Reescribir con el registro adecuado |

---

## 4. Experiencia de usuario (flujo principal)

```
1. Estoy escribiendo en cualquier app (ej. Slack).
2. Selecciono el texto que quiero traducir/mejorar.
3. Pulso el atajo global (ej. ⌥ + T).
4. Aparece un popup flotante junto al cursor con:
   - El idioma detectado.
   - Una o varias variantes de resultado.
   - Botones de acción: [Traducir] [Mejorar] [Tono ▾].
5. Reviso el resultado y elijo:
   - "Reemplazar"  → sustituye el texto seleccionado in-situ.
   - "Copiar"      → al portapapeles.
6. El popup se cierra. Sigo escribiendo.
```

### Variantes de interacción

- **Sin selección de texto:** el atajo abre una ventana de "scratchpad" donde
  escribo o pego texto y obtengo el resultado.
- **Modo rápido:** un segundo atajo (ej. ⌥⇧T) traduce-y-reemplaza directamente
  sin mostrar el popup (para usuarios avanzados que confían en el resultado).
- **Selección de dirección:** por defecto auto-detecta; opción manual para
  forzar ES→EN o EN→ES.
- **Selector de tono:** Formal / Neutral / Casual, recordando la preferencia
  por app cuando sea posible.

---

## 5. Requisitos funcionales

### Must-have (MVP)

- **RF1** — Atajo de teclado global configurable que funciona en cualquier app.
- **RF2** — Capturar el texto seleccionado en la app activa.
- **RF3** — Detección automática de idioma (ES / EN).
- **RF4** — Traducción ES⇄EN vía LLM con calidad natural.
- **RF5** — Corrección ortográfica y gramatical.
- **RF6** — Popup flotante posicionado cerca del cursor/selección.
- **RF7** — Reemplazar texto in-situ (pegar sobre la selección) y/o copiar.
- **RF8** — App en barra de menú con acceso a ajustes.
- **RF9** — Configuración de API key (Claude) almacenada de forma segura.

### Should-have (post-MVP)

- **RF10** — Ajuste de tono (formal/neutral/casual).
- **RF11** — Múltiples variantes de resultado para elegir.
- **RF12** — Scratchpad cuando no hay texto seleccionado.
- **RF13** — Modo "traducir y reemplazar" instantáneo (sin popup).
- **RF14** — Historial de las últimas traducciones.
- **RF15** — Glosario/términos personalizados (ej. nombres propios, jerga).

### Nice-to-have (futuro)

- **RF16** — Soporte de más idiomas además de ES/EN.
- **RF17** — Perfiles de estilo por app (Slack = casual, Mail = formal).
- **RF18** — Atajos de texto/snippets reutilizables.
- **RF19** — Modo offline con modelo local (privacidad).

---

## 6. Requisitos no funcionales

- **Rendimiento:** resultado visible en < 2-3 s para textos cortos (streaming
  del LLM para mostrar el resultado a medida que llega).
- **Privacidad:** el texto se envía a la API del LLM; debe comunicarse
  claramente. API key guardada en el **Keychain** de macOS, nunca en texto plano.
- **Fiabilidad:** manejo de errores de red/API con mensaje claro y opción de
  reintentar; no perder el texto original.
- **Footprint:** consumo de memoria/CPU bajo en reposo (app en barra de menú).
- **Compatibilidad:** macOS reciente (definir versión mínima, ej. macOS 13+).

---

## 7. Diseño técnico

### 7.1 Arquitectura general

```
┌─────────────────────────────────────────────────────────┐
│  App nativa macOS (Swift / SwiftUI + AppKit)             │
│                                                           │
│  ┌────────────┐   ┌──────────────┐   ┌────────────────┐  │
│  │ Menu bar   │   │ Global hotkey │   │ Popup flotante │  │
│  │ (status    │   │ (Carbon/      │   │ (NSPanel       │  │
│  │  item)     │   │  HotKey)      │   │  flotante)     │  │
│  └────────────┘   └──────────────┘   └────────────────┘  │
│         │                │                    │           │
│         └────────────────┴────────────────────┘           │
│                          │                                │
│              ┌───────────▼────────────┐                   │
│              │ Captura de texto:       │                   │
│              │ Accessibility API (AX)  │                   │
│              │ + fallback ⌘C/⌘V        │                   │
│              └───────────┬─────────────┘                  │
│                          │                                │
│              ┌───────────▼────────────┐                   │
│              │ Cliente LLM (Claude)    │                   │
│              │ + prompt + streaming    │                   │
│              └─────────────────────────┘                  │
└─────────────────────────────────────────────────────────┘
                           │
                  ┌────────▼────────┐
                  │  Claude API     │
                  └─────────────────┘
```

### 7.2 Captura y reemplazo de texto (el reto clave)

Para funcionar en **todas** las apps hay dos mecanismos, en orden de preferencia:

1. **Accessibility API (AXUIElement):** lee el texto seleccionado y el campo de
   foco directamente. Es lo más limpio pero no todas las apps lo exponen bien.
2. **Fallback por portapapeles:** simular ⌘C para capturar la selección, hacer
   la operación, y simular ⌘V para reemplazar (preservando y restaurando el
   contenido previo del portapapeles).

> **Permisos:** la app requiere que el usuario conceda permisos de
> **Accesibilidad** en Ajustes del Sistema → Privacidad y Seguridad. Esto es
> obligatorio para hotkeys globales y captura de texto. Hay que diseñar un buen
> onboarding que guíe este paso.

### 7.3 Motor LLM

- **Modelo:** Claude (ej. `claude-haiku-4-5` para latencia baja y costo bajo en
  textos cortos; `claude-sonnet-4-6` si se prioriza calidad).
- **Una sola llamada** resuelve traducir + corregir + mejorar + tono mediante un
  prompt bien diseñado que recibe: texto, dirección (auto/forzada), tono.
- **Streaming** para mostrar el resultado a medida que se genera.
- **Prompt caching** para la parte estática del system prompt (reduce costo y
  latencia en llamadas repetidas).

### 7.4 Stack propuesto

- **Lenguaje:** Swift + SwiftUI (UI) + AppKit (popup flotante, status bar).
- **Hotkeys globales:** librería tipo `HotKey` o `KeyboardShortcuts`.
- **Almacenamiento seguro:** Keychain (API key), `UserDefaults` (preferencias).
- **HTTP/LLM:** `URLSession` contra la API de Claude (o SDK de Anthropic).

> **Nota sobre alternativas:** si se prioriza velocidad de desarrollo sobre
> cobertura total, un MVP en **Electron** o un **launcher tipo Raycast
> extension** podría salir antes, pero la app nativa Swift da la mejor
> experiencia y menor footprint para algo siempre-residente.

---

## 8. Privacidad y seguridad

- El texto seleccionado se envía a un servicio externo (Claude API). Comunicarlo
  con claridad en el onboarding y los ajustes.
- API key en Keychain, nunca en disco en texto plano ni en logs.
- No registrar el contenido de las traducciones por defecto; historial local
  opt-in y borrable.
- Considerar una opción futura de **modelo local/offline** para datos sensibles.
- Revisar los términos de retención de datos del proveedor del LLM.

---

## 9. Métricas de éxito

- **Adopción de uso:** nº de traducciones/día; % que terminan en "Reemplazar".
- **Tiempo a resultado:** latencia mediana < 2.5 s.
- **Tasa de aceptación:** % de resultados aceptados sin re-editar.
- **Cobertura de apps:** funciona correctamente en las top apps objetivo
  (Slack, Mail, Chrome/Docs, Notion).
- **Satisfacción cualitativa:** ¿reemplaza el flujo de copia-pega previo?

---

## 10. Roadmap por fases

### Fase 0 — Validación técnica (spike)
- Probar captura de texto vía Accessibility API + fallback portapapeles en
  Slack, Mail, Google Docs (Chrome) y Notion.
- Confirmar que los permisos y el hotkey global funcionan como se espera.
- **Riesgo principal a despejar antes de invertir en producto.**

### Fase 1 — MVP
- RF1–RF9: atajo global, captura, detección de idioma, traducción + corrección,
  popup, reemplazar/copiar, menú bar, API key segura.
- Una sola dirección de tono (neutral).

### Fase 2 — Calidad de redacción
- RF10 (tono), RF11 (variantes), RF12 (scratchpad), RF13 (modo instantáneo).

### Fase 3 — Personalización
- RF14 (historial), RF15 (glosario), RF17 (perfiles por app).

### Fase 4 — Expansión
- RF16 (más idiomas), RF19 (modelo offline).

---

## 11. Riesgos y mitigaciones

| Riesgo | Impacto | Mitigación |
|--------|---------|------------|
| Apps que no exponen bien la Accessibility API | Alto | Fallback robusto por portapapeles con restauración |
| Permisos de accesibilidad confunden al usuario | Medio | Onboarding guiado paso a paso |
| Latencia del LLM rompe el "instantáneo" | Medio | Streaming + modelo rápido (Haiku) para textos cortos |
| Costo de API por uso | Bajo/Medio | Modelo barato por defecto, prompt caching, límites |
| Privacidad del texto enviado | Medio | Transparencia, Keychain, opción offline futura |
| Notarización/distribución fuera de App Store | Bajo | Firmar y notarizar; o publicar en App Store con sandbox (ojo: el sandbox limita accesibilidad) |

---

## 12. Preguntas abiertas

1. ¿Distribución vía App Store (sandbox limita accesibilidad) o fuera de ella
   (firmada + notarizada)?
2. ¿API key propia del usuario, o un backend propio que gestione las llamadas
   (con tu propia clave y posible suscripción)?
3. ¿Versión mínima de macOS a soportar?
4. ¿Se necesita sincronizar preferencias/glosario entre dispositivos?
5. ¿Nombre del producto?

---

## 13. Próximos pasos recomendados

1. **Hacer el spike de Fase 0** — es lo que decide si el proyecto es viable.
2. Definir las respuestas a las preguntas abiertas (sección 12).
3. Diseñar el prompt del LLM y probarlo con textos reales de tus casos de uso.
4. Maquetar el popup flotante (wireframe).
