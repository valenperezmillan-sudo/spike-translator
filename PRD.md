# PRD — Global Translation and Writing Assistant (macOS)

**Author:** Valentina Perez
**Date:** 2026-05-26
**Status:** Draft v1
**Platform:** macOS (native app)

---

## 1. Executive summary

A native macOS app that lives in the menu bar and is activated with a global
keyboard shortcut. From **any** application where you're writing (Slack, Mail,
Google Docs, Notion, browser, etc.), you select text, press the shortcut, and a
floating popup appears that:

1. **Detects the language** automatically.
2. **Translates** any language into English (and can translate English into
   another target language).
3. **Improves the writing** and fixes spelling/grammar.
4. **Adjusts the tone** (formal / casual) based on context.
5. **Replaces the text in place** or copies it to the clipboard with one click.

The intelligence engine is an **LLM (Claude API)**, which does translation +
correction + style improvement + tone adjustment in a single pass.

---

## 2. Problem and motivation

As a bilingual speaker who writes daily in Spanish and English across many
different tools, today the flow is fragmented:

- Copy text → open DeepL/Google Translate/ChatGPT → paste → translate → copy the
  result → go back to the app → paste. Lots of friction.
- Machine translations sound robotic and don't adjust tone.
- When writing in English (non-native) subtle errors remain that a translator
  doesn't fix.
- There's no single solution that works **across all desktop apps**, not just
  in the browser.

**Goal:** eliminate copy-pasting between tools. Translate and polish text
without leaving where you're writing.

---

## 3. Users and use cases

**Primary user:** bilingual professional (native ES, fluent EN) who communicates
in both languages in work environments.

### Use cases (all in scope)

| # | Case | Example | Expected action |
|---|------|---------|-----------------|
| UC1 | **Write in ES → send in EN** | Draft an email comfortably in Spanish | Translate to polished, natural English |
| UC2 | **Write in EN → improve/correct** | Write in English as a non-native | Fix errors and make it sound native |
| UC3 | **Receive in EN → understand in ES** | An English message arrives | Translate to clear Spanish |
| UC4 | **Adjust tone** | Informal draft for a formal email | Rewrite with the right register |

---

## 4. User experience (main flow)

```
1. I'm writing in any app (e.g. Slack).
2. I select the text I want to translate/improve.
3. I press the global shortcut (e.g. ⌥ + T).
4. A floating popup appears next to the cursor with:
   - The detected language.
   - One or more result variants.
   - Action buttons: [Translate] [Improve] [Tone ▾].
5. I review the result and choose:
   - "Replace"  → replaces the selected text in place.
   - "Copy"     → to the clipboard.
6. The popup closes. I keep writing.
```

### Interaction variants

- **No text selected:** the shortcut opens a "scratchpad" window where I type or
  paste text and get the result.
- **Fast mode:** a second shortcut (e.g. ⌥⇧T) translates-and-replaces directly
  without showing the popup (for power users who trust the result).
- **Direction selection:** auto-detect by default; a manual option to force
  a specific direction.
- **Tone selector:** Formal / Neutral / Casual, remembering the preference
  per app when possible.

---

## 5. Functional requirements

### Must-have (MVP)

- **RF1** — Configurable global keyboard shortcut that works in any app.
- **RF2** — Capture the selected text in the active app.
- **RF3** — Automatic language detection.
- **RF4** — Translation to English (from any language) via LLM with natural quality.
- **RF5** — Spelling and grammar correction.
- **RF6** — Floating popup positioned near the cursor/selection.
- **RF7** — Replace text in place (paste over the selection) and/or copy.
- **RF8** — Menu bar app with access to settings.
- **RF9** — API key configuration (Claude) stored securely.

### Should-have (post-MVP)

- **RF10** — Tone adjustment (formal/neutral/casual).
- **RF11** — Multiple result variants to choose from.
- **RF12** — Scratchpad when no text is selected.
- **RF13** — Instant "translate and replace" mode (no popup).
- **RF14** — History of the last translations.
- **RF15** — Custom glossary/terms (e.g. proper nouns, jargon).

### Nice-to-have (future)

- **RF16** — Support for target languages other than English.
- **RF17** — Per-app style profiles (Slack = casual, Mail = formal).
- **RF18** — Reusable text snippets.
- **RF19** — Offline mode with a local model (privacy).

---

## 6. Non-functional requirements

- **Performance:** result visible in < 2-3s for short texts (LLM streaming to
  show the result as it arrives).
- **Privacy:** text is sent to the LLM API; this must be clearly communicated.
  API key stored in the macOS **Keychain**, never in plain text.
- **Reliability:** handle network/API errors with a clear message and a retry
  option; never lose the original text.
- **Footprint:** low memory/CPU consumption at rest (menu bar app).
- **Compatibility:** recent macOS (define minimum version, e.g. macOS 13+).

---

## 7. Technical design

### 7.1 General architecture

```
┌─────────────────────────────────────────────────────────┐
│  Native macOS app (Swift / SwiftUI + AppKit)             │
│                                                           │
│  ┌────────────┐   ┌──────────────┐   ┌────────────────┐  │
│  │ Menu bar   │   │ Global hotkey │   │ Floating popup │  │
│  │ (status    │   │ (Carbon/      │   │ (floating      │  │
│  │  item)     │   │  HotKey)      │   │  NSPanel)      │  │
│  └────────────┘   └──────────────┘   └────────────────┘  │
│         │                │                    │           │
│         └────────────────┴────────────────────┘           │
│                          │                                │
│              ┌───────────▼────────────┐                   │
│              │ Text capture:           │                   │
│              │ Accessibility API (AX)  │                   │
│              │ + fallback ⌘C/⌘V        │                   │
│              └───────────┬─────────────┘                  │
│                          │                                │
│              ┌───────────▼────────────┐                   │
│              │ LLM client (Claude)     │                   │
│              │ + prompt + streaming    │                   │
│              └─────────────────────────┘                  │
└─────────────────────────────────────────────────────────┘
                           │
                  ┌────────▼────────┐
                  │  Claude API     │
                  └─────────────────┘
```

### 7.2 Text capture and replacement (the key challenge)

To work across **all** apps there are two mechanisms, in order of preference:

1. **Accessibility API (AXUIElement):** reads the selected text and the focused
   field directly. It's the cleanest but not all apps expose it well.
2. **Clipboard fallback:** simulate ⌘C to capture the selection, do the
   operation, and simulate ⌘V to replace it (preserving and restoring the
   previous clipboard content).

> **Permissions:** the app requires the user to grant **Accessibility**
> permissions in System Settings → Privacy & Security. This is mandatory for
> global hotkeys and text capture. A good onboarding must guide this step.

### 7.3 LLM engine

- **Model:** Claude (e.g. `claude-haiku-4-5` for low latency and low cost on
  short texts; `claude-sonnet-4-6` if quality is prioritized).
- **A single call** handles translate + correct + improve + tone via a
  well-designed prompt that receives: text, direction (auto/forced), tone.
- **Streaming** to show the result as it's generated.
- **Prompt caching** for the static part of the system prompt (reduces cost and
  latency on repeated calls).

### 7.4 Proposed stack

- **Language:** Swift + SwiftUI (UI) + AppKit (floating popup, status bar).
- **Global hotkeys:** a library like `HotKey` or `KeyboardShortcuts`.
- **Secure storage:** Keychain (API key), `UserDefaults` (preferences).
- **HTTP/LLM:** `URLSession` against the Claude API (or the Anthropic SDK).

> **Note on alternatives:** if development speed is prioritized over full
> coverage, an MVP in **Electron** or a **Raycast-style launcher extension**
> could ship sooner, but the native Swift app gives the best experience and the
> smallest footprint for something always-resident.

---

## 8. Privacy and security

- The selected text is sent to an external service (Claude API). Communicate
  this clearly in onboarding and settings.
- API key in the Keychain, never on disk in plain text or in logs.
- Don't log translation content by default; local history is opt-in and erasable.
- Consider a future **local/offline model** option for sensitive data.
- Review the LLM provider's data retention terms.

---

## 9. Success metrics

- **Usage adoption:** number of translations/day; % that end in "Replace".
- **Time to result:** median latency < 2.5s.
- **Acceptance rate:** % of results accepted without re-editing.
- **App coverage:** works correctly in the top target apps
  (Slack, Mail, Chrome/Docs, Notion).
- **Qualitative satisfaction:** does it replace the previous copy-paste flow?

---

## 10. Phased roadmap

### Phase 0 — Technical validation (spike)
- Test text capture via Accessibility API + clipboard fallback in
  Slack, Mail, Google Docs (Chrome) and Notion.
- Confirm that permissions and the global hotkey work as expected.
- **The main risk to clear before investing in a product.**

### Phase 1 — MVP
- RF1–RF9: global shortcut, capture, language detection, translation +
  correction, popup, replace/copy, menu bar, secure API key.
- A single tone direction (neutral).

### Phase 2 — Writing quality
- RF10 (tone), RF11 (variants), RF12 (scratchpad), RF13 (instant mode).

### Phase 3 — Personalization
- RF14 (history), RF15 (glossary), RF17 (per-app profiles).

### Phase 4 — Expansion
- RF16 (more target languages), RF19 (offline model).

---

## 11. Risks and mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Apps that don't expose the Accessibility API well | High | Robust clipboard fallback with restoration |
| Accessibility permissions confuse the user | Medium | Step-by-step guided onboarding |
| LLM latency breaks the "instant" feel | Medium | Streaming + fast model (Haiku) for short texts |
| Per-use API cost | Low/Medium | Cheap default model, prompt caching, limits |
| Privacy of the sent text | Medium | Transparency, Keychain, future offline option |
| Notarization/distribution outside the App Store | Low | Sign and notarize; or publish on the App Store with sandbox (note: the sandbox limits accessibility) |

---

## 12. Open questions

1. Distribution via App Store (sandbox limits accessibility) or outside it
   (signed + notarized)?
2. User's own API key, or a custom backend that manages the calls (with your
   own key and a possible subscription)?
3. Minimum macOS version to support?
4. Do preferences/glossary need to sync across devices?
5. Product name?

---

## 13. Recommended next steps

1. **Do the Phase 0 spike** — that's what decides if the project is viable.
2. Define the answers to the open questions (section 12).
3. Design the LLM prompt and test it with real texts from your use cases.
4. Mock up the floating popup (wireframe).
