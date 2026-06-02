# LingoLift

LingoLift is a planned native macOS assistant for improving English expression and reading comprehension during real AI research work.

The app is designed around one global shortcut:

1. Read selected plain text.
2. If no selection exists, read plain text from the clipboard.
3. If neither is available, open manual input.
4. Send the text plus mode hint and pattern definitions to an OpenAI-compatible cloud model.
5. Render structured results for expression, teaching translation, or follow-up questions.

Start with:

- [Product Design Spec](docs/specs/2026-06-03-lingolift-design.md)
- [Initial Task Brief](docs/tasks/initial-implementation-brief.md)
- [Project Guidance](AGENTS.md)

## Provider Direction

Default provider style is OpenAI-compatible cloud APIs. Planned presets:

- SiliconFlow
- DeepSeek
- Doubao/Volcengine
- Custom OpenAI-compatible endpoint

## MVP

The first implementation should focus on a reliable native macOS menu bar app, global shortcut panel, pattern-driven structured model output, explicit copy/replace actions, and favorite-only learning archive.

