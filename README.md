# SpikeTranslator

A translation and writing assistant for macOS. From **any** app (Slack, Mail,
Google Docs, Notion…), you select text, press a global shortcut, and it
translates/improves it instantly using Claude.

- Write in **any language** (Spanish, Polish, Filipino, French…) → it converts
  the text to natural, polished English.
- Write in **English** → it fixes spelling/grammar and makes it sound native.

## Status

Validation spike (Phase 0) **working**: text capture in any app via the
clipboard + a global shortcut, with real translation via the Claude API. See
[PRD.md](PRD.md) for the full product vision and roadmap.

## Requirements

- macOS 13+
- Swift (included with the Xcode Command Line Tools)
- An Anthropic API key (https://console.anthropic.com)

## Setup

1. Copy the config template to your HOME (the app reads the key from there):
   ```
   cp .env.example ~/.spiketranslator.env
   # edit ~/.spiketranslator.env and paste your real key (ANTHROPIC_API_KEY=sk-ant-...)
   ```
2. Build and install the app (this places it in `/Applications`):
   ```
   cd spike && ./build.sh
   ```
3. Launch it:
   ```
   open /Applications/SpikeTranslator.app
   ```
4. Grant the **Accessibility** permission when macOS asks for it
   (System Settings → Privacy & Security → Accessibility). Restart the app
   after granting the permission.
5. *(Optional)* Add SpikeTranslator to **Settings ▸ General ▸ Login Items**
   so it starts automatically on login.

## Usage

Select text in any app and press **⌥⌘T** (Option + Command + T).
The selected text is replaced with the translated/corrected version.

While processing, the menu bar icon changes to ⏳. If there's an error, a brief
floating HUD appears with the reason.

## Logs and diagnostics

Everything the app does is logged with a timestamp to
`~/Library/Logs/SpikeTranslator.log`. To watch it live:

```
tail -f ~/Library/Logs/SpikeTranslator.log
```

From the 🔤 menu bar icon you can:
- **Test now**: fires the round-trip without the shortcut (useful if ⌥⌘T doesn't seem to respond).
- **Open log** / **Show log in Finder**.

## If you lose the Accessibility permission after a rebuild

This happens because the ad-hoc signature changes. Recipe:
```
pkill -x SpikeTranslator
tccutil reset Accessibility com.valentina.spiketranslator
open /Applications/SpikeTranslator.app
# grant the permission when the dialog appears, then:
pkill -x SpikeTranslator
open /Applications/SpikeTranslator.app
```

## Structure

```
.
├── PRD.md                 Product document (vision, requirements, roadmap)
├── spike/
│   ├── Sources/main.swift Spike source code
│   └── build.sh           Builds and packages the .app
├── .env.example           Config template (no secrets)
└── .gitignore
```

## Security

The API key is read from `.env` (git-ignored) or from the macOS Keychain.
**Never** commit your `.env` with the real key to a repository.
