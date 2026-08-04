# HANDOFF — SpikeTranslator

Continuity document: what's on the table, what to decide, and what to do next.
Meant to let you resume in a future session without losing context.

For the current project state see [STATUS.md](STATUS.md).
For the product vision see [PRD.md](PRD.md).

---

## Prioritized TODOs

### 1. ~~Bug: empty selection translates the previous clipboard~~ ✅ FIXED
**Severity:** medium. **Effort:** low (~15 min). **Status:** done.

If you pressed ⌥⌘T with no text selected, the app used to translate whatever was
last in the clipboard instead of warning "no selection".

**Fix applied:** in `spike/Sources/main.swift` (in `runRoundTrip`), if after the
timeout `pb.changeCount == beforeCount`, the app shows the "No text selected"
HUD and aborts — without reading the clipboard.

### 2. Decide the fate of the floating popup (RF6)
The current decision was to *defer* it. Before investing in Phase 1 it's worth
revisiting: does instant mode cover the real use case, or is preview/editing
needed before pasting? Without this, the PRD roadmap loses meaning.

### 3. Minimal onboarding
Today the install requires knowing manual steps (cert, .env, permissions).
Acceptable while you're the only user. If someone else is going to use it, a
guided first run is needed that verifies and opens Settings for the
Accessibility permission.

### 4. Tone selector (RF10)
Serious UI work. Probably requires RF6 (popup) first — without a popup there's
nowhere to pick the tone.

### 5. LLM streaming
The PRD asks for it for perceived latency (non-functional RF). It means
switching `URLSession.dataTask` for a streaming request and an incremental
buffer.

---

## Setup on a new machine

If you reinstall the OS or move to another Mac:

```
# 1) Create the self-signed certificate (one-time):
cd spike && ./create-codesign-cert.sh

# 2) Create the API key file:
cp .env.example ~/.spiketranslator.env
# edit ~/.spiketranslator.env and paste the real key

# 3) Build and install:
./build.sh

# 4) Grant the Accessibility permission when macOS asks:
open /Applications/SpikeTranslator.app
# (toggle SpikeTranslator in Settings ▸ Privacy ▸ Accessibility)
pkill -x SpikeTranslator
open /Applications/SpikeTranslator.app

# 5) (Optional) add to Login Items for auto-start.
```

---

## Decisions made (log)

- **2026-05-26** — Stack: native macOS app (Swift), not a browser extension.
- **2026-05-26** — Engine: Claude API (`claude-haiku-4-5`).
- **2026-06-03** — Defer the floating popup (RF6). Instant mode is the primary
  mode today. Revisit before Phase 1.
- **2026-06-03** — Sign with a stable self-signed certificate, not ad-hoc.
  Fixes losing the Accessibility permission across rebuilds.
- **2026-06-03** — Canonical install at `/Applications`, not in Google Drive.
- **2026-06-03** — `~/.spiketranslator.env` is the single source of the API key
  for the installed app. The `.env` at the project root was removed.
- **2026-08-04** — Engine now translates ANY language → English (previously
  ES⇄EN only). Also added prompt-injection protection (selection wrapped in
  `<texto>...</texto>` tags, treated as data) and retries with exponential
  backoff for transient server errors.

## Open questions (from the PRD)

1. **Distribution:** App Store (with sandbox, which limits Accessibility) or
   signed+notarized outside the Store?
2. **API key:** does each user bring their own, or is there a backend with a
   subscription?
3. **Minimum macOS:** 13.0 declared in Info.plist; untested on older versions.
4. **Syncing** preferences/glossary across devices: pending.
5. **Product name:** "SpikeTranslator" is a spike name, not a product name.

## Live risks

- **API key in `~/.spiketranslator.env`:** plain text in home, unencrypted
  beyond file permissions. Acceptable for a personal spike. For a product:
  force the Keychain as the single source and delete the .env after reading it.
- **No tests:** changes to `main.swift` are validated by hand. OK for a spike;
  a risk as the code grows.
- **Self-signed certificate expires in 10 years (2036).** When it expires you
  have to recreate it and re-grant the Accessibility permission. Not urgent.
