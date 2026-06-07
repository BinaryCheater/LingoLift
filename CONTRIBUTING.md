# Contributing

Contributions are welcome. Keep changes aligned with LingoLift's product contract: the app should help users learn and express English better, not behave like a generic automatic translator.

## Development Setup

```bash
swift test
swift run LingoLift
```

For app-bundle behavior:

```bash
scripts/build-app.sh
open build/LingoLift.app
```

## Guidelines

- Keep prompt construction out of SwiftUI views. Use `PatternEngine` or service-layer code.
- Preserve explicit user control for replacement. Never silently overwrite user text.
- Treat selection and clipboard handling as reliability-sensitive.
- Store provider API keys in Keychain.
- Add focused tests for PatternEngine behavior, provider request construction, schema parsing, storage, and selection/clipboard edge cases.
- Do not commit generated build products, credentials, local `.env` files, or signing assets.

## Pull Request Checklist

Before submitting:

```bash
swift test
scripts/build-app.sh
codesign --verify --deep --strict build/LingoLift.app
```

Also run a secret scan or manually review any matches from:

```bash
rg -n --hidden --glob '!.git/**' --glob '!.build/**' --glob '!build/**' \
  '(api[_-]?key|secret|token|password|authorization|bearer|sk-[A-Za-z0-9]|BEGIN .*PRIVATE KEY|/Users/)'
```
