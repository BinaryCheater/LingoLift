# Privacy

LingoLift is a local macOS app that sends text to the provider configured by the user. The app itself does not include telemetry, analytics, crash reporting, or automatic history sync.

## What The App Reads

When the global shortcut is triggered, LingoLift attempts to read input in this order:

1. Current selected plain text.
2. Clipboard plain text.
3. Manual text entered by the user.

Non-text clipboard data, including images, files, attachments, and rich clipboard objects, is ignored.

## What Leaves The Device

The selected, clipboard, or manually entered text is sent to the configured OpenAI-compatible provider when the user runs a model request. Provider behavior is governed by that provider's terms and privacy policy.

LingoLift does not send data to a first-party LingoLift server.

## What Is Stored Locally

- Provider API keys are stored in macOS Keychain.
- General settings are stored in local user defaults.
- The learning archive stores only user-favorited items by default.

The app does not automatically save every request.

## Replacement Safety

LingoLift never lets the model directly modify text. The model returns candidates. The user chooses a candidate and explicitly copies or replaces text.

Replacement is only offered for real active selections. Clipboard-sourced input defaults to Copy.

## Public Repository Hygiene

This repository should not contain personal provider keys, local `.env` files, generated app bundles, provisioning profiles, or private signing assets. The `.gitignore` is configured to exclude those common files.
