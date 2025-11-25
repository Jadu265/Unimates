# unimatesapps

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## AI Assistant (Claude Haiku 4.5)

This project contains an optional AI study assistant feature powered by Anthropic's Claude Haiku.

### Enabling Globally
Set the Firebase Realtime Database key:
```
features/claude_haiku_enabled = true
```

### Per-User Toggle
Each user can opt in/out via the Settings screen. Preference stored at:
```
users/<uid>/aiSettings/claudeEnabled = true|false
```

### API Key Setup (Do NOT commit keys)
Run the app with:
```
flutter run --dart-define=ANTHROPIC_API_KEY=sk-your-key-here
```

If no key is provided the AI calls return a disabled placeholder.

### Sample Usage
```
final text = await ClaudeService.generate(prompt: 'Summarize chapter 5 on recursion.');
```

### Notes
- The service uses minimal tokens (256) for fast responses.
- Expand error handling or caching as needed.
