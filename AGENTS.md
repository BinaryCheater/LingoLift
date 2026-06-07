# LingoLift Project Guidance

## Product Intent

LingoLift is a native macOS English expression and teaching assistant for researchers, students, and technical writers who want to reduce dependency on ordinary translation tools and improve real English reading and writing ability.

The product is not a generic translator. It should help the user:

- Express Chinese, rough English, or mixed thoughts in idiomatic English.
- Understand papers, documentation, and AI conversations through teaching-oriented translation.
- Learn reusable academic phrases, syntax patterns, and wording choices from real usage.

## Core UX Contract

- The primary interaction is one global shortcut.
- On shortcut:
  1. Try to read currently selected plain text.
  2. If there is no selected text, read plain text from the clipboard.
  3. Ignore images, files, attachments, and non-text clipboard content.
  4. If neither source has usable plain text, open a manual input field.
- The floating panel has mode tabs such as `Express`, `Teach Translate`, and `Ask`, but these are hints, not hard-coded business branches.
- The model receives the input, mode hint, available patterns, user profile, and required output contract. It chooses the final pattern and returns structured output.
- The UI renders structured output by pattern.
- Replacement is only shown when input came from a real active selection. Clipboard-sourced input should default to Copy in the MVP, not Replace.
- The model must never directly modify text. The user chooses a candidate and confirms insertion or replacement.

## Technical Direction

- Build as a native macOS app using SwiftUI plus AppKit where needed.
- Use SwiftUI for settings, the floating assistant panel, and learning archive views.
- Use AppKit/macOS services for global shortcuts, focus/selection handling, pasteboard, Accessibility permissions, and panel positioning.
- Model providers should be OpenAI-compatible cloud APIs.
- Provider presets should include SiliconFlow, DeepSeek, Doubao/Volcengine, and custom OpenAI-compatible.
- Provider configuration should be expressed as `baseURL`, `apiKey`, `model`, optional headers, timeout, temperature, and provider capability flags.
- API keys should be stored in Keychain, not plain local preferences.
- Do not put prompt construction in views. Keep it in a PatternEngine/service layer.
- Prefer a local persistent store for favorite items and learning archive data; SQLite is the planned long-term storage direction.

## Pattern Engine

The PatternEngine owns prompt construction, pattern definitions, schema validation, repair, and transformation into view models.

Initial patterns:

- `express`: for Chinese, rough English, or mixed text that needs idiomatic English expression.
- `teach_translate`: for reading English passages with translation plus teaching notes.
- `ask_followup`: for follow-up questions about a selected result or passage.

Requests should use ordinary prompt messages plus parameterized payloads. Do not use tool calling unless the app later needs the model to request executable app-side actions.

For providers that support strict JSON schema output, use it. For ordinary OpenAI-compatible providers, use JSON object mode where available, then perform local schema validation, one repair attempt, and fallback display if needed.

## Learning Archive

- Save only user-favorited items by default.
- Do not automatically save every request.
- A favorite should store the source text, result text, pattern, note type, explanation, tags, source app if available, and timestamps.
- The archive should support search, tags, delete, and future export.

## MVP Scope

Build first:

- Menu bar app and settings.
- Global shortcut floating panel.
- Selection text, clipboard text, and manual input source flow.
- OpenAI-compatible provider presets.
- PatternEngine with structured output.
- Express result UI with candidates, explanation, Copy, Replace, Favorite.
- Teach Translate result UI with Chinese translation, English gist, phrase notes, syntax notes, style notes, and transferable expressions.
- Ask follow-up UI.
- Favorite-only learning archive.

Defer:

- Browser extensions.
- PDF embedded sidebars.
- OCR/image translation.
- Automatic full history logging.
- Complex spaced review.
- Multi-device sync.
- Local-model-specific optimization.

## Engineering Expectations

- Keep modules small and explicitly named.
- Prefer testable service boundaries over view-driven business logic.
- Add tests around PatternEngine, provider request construction, schema parsing, learning storage, and clipboard/selection edge cases where practical.
- Treat selection/clipboard behavior as reliability-sensitive. Preserve the user's clipboard when using temporary copy to inspect selection.
- Never silently overwrite user text. Replacement must be explicit and recoverable.
