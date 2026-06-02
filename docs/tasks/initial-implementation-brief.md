# Initial Implementation Brief

## Recommended First Milestone

Create a minimal native macOS app that proves the core loop:

`shortcut -> selected/plain clipboard/manual text -> PatternEngine -> OpenAI-compatible provider -> structured result -> Copy/Replace/Favorite`

## Suggested Order

1. Scaffold a native macOS app.
2. Add menu bar lifecycle and settings shell.
3. Implement provider config model and one custom OpenAI-compatible provider.
4. Implement PatternEngine with mocked provider responses.
5. Build floating assistant panel for structured mock results.
6. Add clipboard plain-text source handling.
7. Add selected-text capture and permission guidance.
8. Add explicit Copy and Replace actions.
9. Add Favorite and local store.
10. Add provider presets for SiliconFlow, DeepSeek, and Doubao/Volcengine.

## Early Test Cases

- Chinese thought: "这个方法在分布变化下更稳健".
- Rough English: "This method is more stable when data distribution changes."
- Mixed input: "这个 kernel fusion approach 怎么说更像论文?"
- Paper sentence: "Our method is robust to distribution shifts induced by changes in workload characteristics."
- Clipboard image only: should be ignored.
- No selection and no text clipboard: should open manual input.

## Non-Negotiable Behavior

- Do not auto-replace text without user confirmation.
- Do not use clipboard content unless it is plain text.
- Do not save requests automatically. Save only favorites.
- Do not let UI views construct prompts directly.
- Do not depend on tool calling for pattern selection.

