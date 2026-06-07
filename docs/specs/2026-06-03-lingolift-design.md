# LingoLift Product Design Spec

Date: 2026-06-03

## 1. Product Goal

LingoLift is a native macOS app that helps researchers, students, and technical writers improve English reading and writing during real work. It should support two primary needs:

- When the user wants to express an idea in English but does not know how, LingoLift suggests idiomatic expressions and can insert or replace text after confirmation.
- When the user reads papers, documentation, AI chat, or technical text, LingoLift translates and explains the passage in a teaching-oriented way.

The product should avoid becoming a plain translation tool. Every useful answer should help the user understand English usage, phrase choice, syntax, tone, or transferable academic writing patterns.

## 2. Core Workflow

The app runs as a macOS menu bar app with one global shortcut.

When the shortcut is pressed:

1. Try to read currently selected plain text.
2. If there is no selected text, read plain text from the clipboard.
3. Ignore clipboard images, files, attachments, and non-text content.
4. If no usable text exists, open a manual input field.
5. Show a floating assistant panel near the current focus or centered as fallback.

The floating panel has mode tabs:

- `Express`
- `Teach Translate`
- `Ask`

The selected tab is a mode hint, not a hard branch. The app sends the input, hint, available patterns, and output schema to the model. The model chooses the best pattern and returns structured output. The UI renders the returned pattern.

## 3. Expression Assistance

Expression assistance handles Chinese thoughts, rough English, and mixed Chinese-English notes.

Expected output:

- 2-3 candidate English expressions.
- Tone or context labels such as academic, concise, natural, or direct.
- Explanation of why the expression works.
- Potential issue or nuance for each candidate.
- Optional transferable phrases that can be favorited.

Actions:

- `Copy`: copies the chosen candidate.
- `Replace`: only available when the input came from a real active selection.
- `Favorite`: saves selected candidate or phrase to the learning archive.

Replacement must be user-confirmed. The model never directly changes user text.

## 4. Teaching Translation

Teaching translation combines normal translation with layered explanation.

Default output:

- Smooth Chinese translation.
- One-sentence English gist.
- Key phrase explanations.
- Syntax or clause structure notes.
- Style, tone, or academic usage notes.
- Transferable expressions the user can reuse in writing.

The design should prioritize immediate comprehension first, then teaching. The UI should avoid overwhelming the user by showing a compact summary with expandable teaching sections.

## 5. Follow-Up Ask

The `Ask` mode lets the user ask questions about the current passage or previous result.

Examples:

- "Why is robust better than stable here?"
- "Can this sound more like paper writing?"
- "What is the nuance of this phrase?"

The request should include the source text, previous structured result when available, and the user's question.

## 6. Pattern Engine

The PatternEngine is responsible for prompt construction, pattern definitions, output contracts, schema validation, repair, fallback handling, and conversion into UI view models.

Initial patterns:

### express

Used for Chinese, rough English, or mixed notes that should become better English.

Fields:

- candidates
- tone
- use case
- why it works
- possible issue
- transferable expressions

### teach_translate

Used for reading and understanding English passages.

Fields:

- translation_zh
- gist_en
- key_phrases
- syntax_notes
- style_notes
- transferable_expressions

### ask_followup

Used for follow-up questions over a source passage or previous result.

Fields:

- answer
- explanation
- examples
- phrase comparisons
- transferable expressions

## 7. Model Request Strategy

The app should not use tool calling for basic pattern selection. The model request should use ordinary messages plus a parameterized payload.

Conceptual payload:

```json
{
  "mode_hint": "express",
  "input_text": "...",
  "available_patterns": ["express", "teach_translate", "ask_followup"],
  "user_profile": "Researcher or technical writer improving English reading and writing for academic and engineering work.",
  "output_contract": {
    "must_return_json": true,
    "must_choose_pattern": true,
    "allowed_patterns": ["express", "teach_translate", "ask_followup"]
  }
}
```

The API top-level request remains provider-standard: model, messages, temperature, response format, and provider-specific extras.

The response should use a common envelope:

```json
{
  "pattern": "express",
  "confidence": 0.92,
  "reason": "Input is a Chinese thought asking for English expression.",
  "result": {}
}
```

For providers that support strict JSON schema, use strict schema output. For ordinary OpenAI-compatible providers, use JSON object mode when available, then validate locally. If validation fails, attempt one repair request. If repair fails, show a fallback raw answer with a parsing warning.

## 8. Provider Layer

The provider layer should use OpenAI-compatible cloud APIs.

Provider presets:

- SiliconFlow
- DeepSeek
- Doubao/Volcengine
- Custom OpenAI-compatible endpoint

Each provider config should include:

- base URL
- API key
- model
- optional headers
- timeout
- temperature
- capability flags, such as strict JSON schema support, JSON object mode support, and extra body support

Provider-specific parameters should stay in provider adapters, not leak into views.

## 9. Selection, Clipboard, and Replacement

Input source priority:

1. Current selected plain text.
2. Clipboard plain text.
3. Manual input.

The app must ignore images, files, attachments, and non-text clipboard data.

Selection reading may use Accessibility APIs or a temporary copy strategy. If a temporary copy is used, the app should preserve and restore the user's previous clipboard where possible.

Replacement rules:

- `Replace` is available only for real active selection input.
- Clipboard-sourced input should not show Replace by default.
- All replacement requires explicit user confirmation.
- Replacement can use temporary pasteboard injection and simulated paste.
- If replacement fails, degrade to Copy.

## 10. Learning Archive

The archive saves only user-favorited items by default.

A favorite stores:

- source text
- result text
- pattern
- note type
- explanation
- tags
- source app if available
- created and updated timestamps

Archive sections:

- Phrase Bank
- My Mistakes
- Paper Language

MVP archive features:

- list
- search
- tag filter
- delete

Deferred archive features:

- weekly summaries
- generated exercises
- spaced review
- sync

## 11. Architecture

Suggested modules:

- `SelectionBridge`: global selection, clipboard text, replacement, permission checks.
- `AssistantPanel`: floating UI and mode-hint controls.
- `PatternEngine`: prompt building, pattern selection contract, schema validation, repair, and view model creation.
- `LLMProvider`: OpenAI-compatible request execution and provider adapters.
- `LearningStore`: local favorite persistence and search.
- `SettingsStore`: provider presets, API keys, shortcut, and defaults.

SwiftUI should own high-level views. AppKit should handle global shortcut registration, menu bar behavior, panel positioning, pasteboard, Accessibility, and focused app interactions.

## 12. MVP Scope

Build first:

- Menu bar app and settings.
- One global shortcut.
- Selection text, clipboard text, manual input source flow.
- Floating assistant panel with mode tabs as hints.
- PatternEngine with `express`, `teach_translate`, and `ask_followup`.
- OpenAI-compatible provider presets.
- Structured output validation and repair fallback.
- Express result UI with Copy, Replace, and Favorite.
- Teach Translate result UI with translation and layered teaching notes.
- Ask follow-up UI.
- Favorite-only learning archive.

Defer:

- Browser extension.
- PDF embedded side panel.
- OCR/image translation.
- Automatic full history saving.
- Complex review/spaced repetition.
- Multi-device sync.
- Local model tuning.

## 13. Testing Strategy

Unit tests:

- Pattern selection over Chinese, rough English, mixed input, and long English paragraphs.
- JSON/schema parsing and repair fallback.
- Provider request construction for each preset.
- LearningStore create, search, tag filter, delete.

Manual or integration tests:

- Chrome/Safari web input fields.
- Web article selection.
- Preview/Zotero/PDF selection.
- Obsidian, VS Code, Mail, and other ordinary text inputs.
- No Accessibility permission.
- No selected text but text clipboard exists.
- Clipboard contains image/file/non-text only.
- Model returns malformed JSON.
- Network failure or provider timeout.

## 14. Initial Defaults

- Default shortcut: `Option + Space`, configurable in settings.
- Clipboard or manual-input results: MVP supports Copy and Favorite; direct insert-at-cursor is deferred.
- API keys: store in Keychain from the first implementation.
- Learning archive: use SQLite with a small repository layer.
- Floating panel density: compact summary first, expandable teaching sections.
