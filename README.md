# LingoLift

LingoLift is a native macOS assistant for improving English expression and reading comprehension while working in research, engineering, and technical writing contexts.

It is not intended to be a plain translator. The core workflow is: capture selected text with one shortcut, ask an OpenAI-compatible model for structured help, then let the user copy, replace, or favorite the result explicitly.

## Features

- Menu bar macOS app built with SwiftUI and AppKit.
- Global shortcut workflow, defaulting to `Command+Shift+L`.
- Input source order: selected plain text, clipboard plain text, then manual input.
- OpenAI-compatible provider presets for SiliconFlow, DeepSeek, Doubao/Volcengine, and custom endpoints.
- Pattern-driven responses for:
  - `Express`: turn Chinese, rough English, or mixed notes into idiomatic English.
  - `Teach Translate`: translate English passages with phrase, syntax, and style notes.
  - `Ask`: ask follow-up questions about wording or meaning.
- Explicit Copy, Replace, and Favorite actions.
- Favorite-only learning archive.
- API keys stored in macOS Keychain.
- Optional Dock icon visibility.

## Privacy Model

LingoLift is designed to avoid silent data collection.

- It does not automatically save every request.
- Only user-favorited items are stored in the local archive.
- API keys are saved in macOS Keychain, not in plain preferences.
- Clipboard content is used only when no selected plain text is available.
- Images, files, attachments, and non-text clipboard content are ignored.
- Replacement never happens automatically; the user must explicitly choose a candidate and confirm replacement.

See [PRIVACY.md](PRIVACY.md) for details.

## Requirements

- macOS 14 or later.
- Swift 6 toolchain.
- A configured OpenAI-compatible provider if you want live model responses.
- macOS Accessibility and Input Monitoring permissions for reliable selection capture and replacement.

## Quick Start

Run tests:

```bash
swift test
```

Run from SwiftPM:

```bash
swift run LingoLift
```

Build and open an app bundle:

```bash
scripts/build-app.sh
open build/LingoLift.app
```

`swift run LingoLift` keeps the terminal attached. The app bundle flow is closer to normal macOS usage.

## Configuration

Open Settings in the app to configure:

- Provider preset, base URL, model, timeout, temperature, and provider capabilities.
- API key for the selected provider.
- Global shortcut.
- Extra PatternEngine instructions.
- Floating panel font size.
- Whether LingoLift appears in the Dock.

Provider API keys are saved per preset account in Keychain.

## Repository Layout

```text
Sources/
  LingoLiftApp/        SwiftUI/AppKit app shell, menu bar UI, settings, panels
  LingoLiftCore/       Provider layer, PatternEngine, models, storage support
Tests/
  LingoLiftAppTests/
  LingoLiftCoreTests/
Design/               Source logo SVG
docs/                 Product spec and implementation notes
scripts/build-app.sh  Local debug app-bundle builder
```

## Development Checks

Before opening a PR or publishing a build:

```bash
swift test
scripts/build-app.sh
codesign --verify --deep --strict build/LingoLift.app
```

## Security

Do not commit API keys, provider credentials, local `.env` files, provisioning profiles, or generated app bundles. See [SECURITY.md](SECURITY.md) for vulnerability reporting and public-repo hygiene notes.

## License

LingoLift is released under the MIT License. See [LICENSE](LICENSE).
