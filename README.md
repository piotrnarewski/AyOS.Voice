# AyOS Voice

AyOS Voice is a totally vibecoded native macOS menu-bar dictation MVP. Hold hotkey, speak, release hotkey, and the app transcribes with MLX Audio Swift locally, formats with an MLX LLM, then pastes the text into the focused app.

## Requirements

- macOS 14+
- Apple Silicon
- Swift command-line tools or Xcode 16+
- Network access on first build/run so SwiftPM can fetch MLX dependencies and download selected Hugging Face models
- Microphone, Accessibility, and Input Monitoring permissions for full operation. On first launch, grant all three in System Settings, then restart the app so the event tap and synthetic paste events are trusted.

## Build

```bash
scripts/build-app.sh
open .build/AyOSVoice.app
```

The script builds the `AyOSVoice` Xcode scheme, wraps the release executable and package resource bundles in `.build/AyOSVoice.app`, adds the microphone usage description, and signs the bundle with `AyOSVoice.entitlements`.

Local builds use ad-hoc signing. For Developer ID signing, pass a signing identity:

```bash
SIGN_IDENTITY="Developer ID Application: Example, Inc. (TEAMID)" scripts/build-app.sh
```

## First Run

The first app launch may download the selected Hugging Face models:

- `mlx-community/whisper-large-v3-turbo`
- `mlx-community/Qwen2.5-1.5B-Instruct-4bit`

RAM usage on startup with these models - 4GB

Default shortcut: Ctrl+Option+Space

Keep the app open while the menu-bar icon shows model loading. Recording shortcut is ignored until both models are ready, which avoids duplicate downloads or duplicate model initialization.

## Development Commands

```bash
env CLANG_MODULE_CACHE_PATH="$PWD/.build/clang-module-cache" \
  swift run --disable-sandbox \
  --cache-path "$PWD/.build/swiftpm-cache" \
  --config-path "$PWD/.build/swiftpm-config" \
  --security-path "$PWD/.build/swiftpm-security" \
  AyOSVoiceCoreSmokeTests
```

```bash
env CLANG_MODULE_CACHE_PATH="$PWD/.build/clang-module-cache" \
  swift build --disable-sandbox \
  --cache-path "$PWD/.build/swiftpm-cache" \
  --config-path "$PWD/.build/swiftpm-config" \
  --security-path "$PWD/.build/swiftpm-security" \
  --product AyOSVoice
```

## License

AyOSVoice is licensed under the MIT License. See [LICENSE](./LICENSE).

This project uses third-party dependencies under MIT and Apache-2.0 licenses.
See [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md).
