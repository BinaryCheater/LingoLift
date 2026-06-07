# Security

## Supported Versions

LingoLift is currently an early project. Security fixes are expected to land on the default branch.

## Reporting A Vulnerability

If this project is hosted on GitHub, please report security issues privately through GitHub's vulnerability reporting feature when available. If private reporting is not enabled, open a minimal issue that describes the affected area without posting secrets, tokens, or exploit details.

## Secret Handling

LingoLift stores provider API keys in macOS Keychain. API keys, `.env` files, local configuration dumps, signing identities, provisioning profiles, and app bundles should not be committed.

Before publishing or tagging a release, run:

```bash
rg -n --hidden --glob '!.git/**' --glob '!.build/**' --glob '!build/**' \
  '(api[_-]?key|secret|token|password|authorization|bearer|sk-[A-Za-z0-9]|BEGIN .*PRIVATE KEY|/Users/)'
```

Review any matches manually. Test placeholders are acceptable only when they cannot be mistaken for real credentials.
