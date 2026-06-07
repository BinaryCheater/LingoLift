# Public Release Checklist

Use this checklist before publishing LingoLift as a public GitHub repository or tagging a release.

## Repository Contents

- [ ] `LICENSE` exists and matches the intended license.
- [ ] `README.md` explains the app, privacy model, setup, and development workflow.
- [ ] `PRIVACY.md`, `SECURITY.md`, and `CONTRIBUTING.md` are present.
- [ ] Generated folders such as `.build/`, `build/`, `DerivedData/`, app bundles, archives, and `.DS_Store` files are absent or ignored.
- [ ] No signing assets, provisioning profiles, private keys, `.env` files, or local config dumps are present.

## Privacy And Secret Scan

Run:

```bash
rg -n --hidden --glob '!.git/**' --glob '!.build/**' --glob '!build/**' \
  '(api[_-]?key|secret|token|password|authorization|bearer|sk-[A-Za-z0-9]|BEGIN .*PRIVATE KEY|/Users/)'
```

Review every match. Expected matches include documentation that explains API-key handling and source code that stores provider keys in Keychain. There should be no real credential values.

Also check for accidentally committed local files:

```bash
find . -maxdepth 4 -type f \
  \( -name '.DS_Store' -o -name '*.pem' -o -name '*.p12' -o -name '*.mobileprovision' -o -name '*.env' -o -name '*.key' \) \
  -not -path './.git/*'
```

## Verification

Run:

```bash
swift test
scripts/build-app.sh
codesign --verify --deep --strict build/LingoLift.app
```

## Release Notes

- [ ] State that this is an early macOS app.
- [ ] Mention that live model responses require a user-configured OpenAI-compatible provider.
- [ ] Mention required macOS permissions for selection capture and replacement.
- [ ] Mention that only favorited items are stored by default.
