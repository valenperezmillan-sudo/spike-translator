# STATUS — SpikeTranslator

**Last updated:** 2026-08-04
**Current phase:** Phase 0 (spike) — validated and consolidated. Not a product yet.

## What it does today

Native macOS app that lives in the menu bar (🔤 icon). Global shortcut **⌥⌘T**:
captures the selection from the active app by simulating ⌘C, sends the text to
Claude (model `claude-haiku-4-5`), and pastes the result in place. Detects the
language automatically: any non-English language → English (translates),
English → English (corrects/improves).

## Coverage vs PRD

| Req | Description | Status |
|-----|-------------|--------|
| RF1 | Configurable global shortcut | 🟡 fixed (⌥⌘T), not configurable |
| RF2 | Selection capture | ✅ via clipboard |
| RF3 | Language detection | ✅ via LLM prompt |
| RF4 | Translation to English (any language) | ✅ |
| RF5 | Spelling/grammar correction | ✅ |
| RF6 | Floating popup with preview | ❌ deferred (instant mode instead) |
| RF7 | Replace in place | ✅ |
| RF8 | Menu bar app | ✅ |
| RF9 | Secure API key (Keychain) | ✅ + reads from `~/.spiketranslator.env` |
| RF10 | Tone selector | ❌ |
| RF11 | Result variants | ❌ |
| RF12 | Scratchpad with no selection | ❌ |
| RF13 | Instant mode | ✅ (de facto, the only mode today) |

## Structure

```
.
├── PRD.md                      Vision, requirements, roadmap
├── README.md                   Quick start
├── STATUS.md                   This file
├── HANDOFF.md                  Next steps and context to resume
├── .env.example                Template; the real file lives in ~/.spiketranslator.env
├── .gitignore
└── spike/
    ├── Sources/main.swift      All the code (~400 lines)
    ├── build.sh                Builds + installs to /Applications
    └── create-codesign-cert.sh Creates a self-signed cert (one-time setup)
```

## Operational state

- **Installed at:** `/Applications/SpikeTranslator.app` (stable, outside Google Drive).
- **Signature:** self-signed certificate `SpikeTranslator Dev` in the `login` keychain.
  That's why the Accessibility permission **persists across rebuilds**.
- **API key:** read from `~/.spiketranslator.env` and cached in the Keychain (service `com.valentina.spiketranslator`).
- **Logs:** `~/Library/Logs/SpikeTranslator.log` (timestamped, writes at every step).
- **Auto-start:** configured manually in Settings ▸ General ▸ Login Items.

## User feedback

- **While translating:** the menu bar icon goes 🔤 → ⏳ → 🔤.
- **On error:** floating HUD near the top of the screen for ~3.5s with the error message.
- **On success:** the text is replaced in place (that IS the confirmation).

## Known bugs and limitations

See [HANDOFF.md](HANDOFF.md) for the prioritized list.

- **Empty selection used to translate the previous clipboard.** Fixed: the app
  now detects "no selection" (clipboard `changeCount` unchanged) and shows the
  error HUD instead of translating stale clipboard content.
- **No onboarding.** A cold install requires knowing the steps.
- **No preview** of the result before accepting (a conscious decision to defer RF6).
- **No LLM streaming** — the user waits 1-3s with no partial text.
- **No automated tests.**
- **Hotkey ⌥⌘T not configurable** from the app.
