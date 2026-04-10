# Severance - Demucs Audio Stem Separator

A macOS app for separating audio files into individual stems (vocals, drums, bass, other) using the Demucs library.

## Features

- Drag & drop audio file input
- Automatic audio stem separation using Demucs
- Built-in audio playback for each stem
- Export individual stems
- Automatic dependency installation on first run (no manual setup required)
- Isolated Python environment (won't affect your system Python)

## Project Status

✅ Swift UI complete and compiling
✅ Download-on-first-launch architecture implemented
⏳ Ready for testing

## Requirements

- macOS 14.2+
- Python 3.8+ (usually pre-installed on macOS, or install from python.org or Homebrew)
- Internet connection for first launch (to download dependencies)

## Building the Project

### Prerequisites

- Xcode 15.4+
- macOS 14.2+

### Build Steps

Simply open `severance.xcodeproj` in Xcode and press Cmd+B to build.

No Python backend building required - dependencies are downloaded automatically on first launch.

## Testing the App

1. Build and run in Xcode (Cmd+R)
2. On first launch, the app will:
   - Create an isolated Python virtual environment in `~/Library/Application Support/severance/python_env/`
   - Download and install PyTorch, Demucs, and dependencies (~2GB, takes 5-10 minutes)
   - Download the Demucs model (~300MB)
3. Drag an audio file (MP3, WAV, FLAC) to the left side
4. Wait for processing (typically 1-5 minutes depending on file length and Mac performance)
5. The 4 stems will appear on the right side:
   - 🎤 Vocals (blue)
   - 🥁 Drums (orange)
   - 🎸 Bass (purple)
   - 🎹 Other (green)
6. Click play buttons to preview each stem
7. Click download button to export individual stems

## Architecture

- **Swift/SwiftUI Frontend**: Handles UI, file management, and audio playback
- **Python Virtual Environment**: Created in `~/Library/Application Support/severance/python_env/` on first launch
- **Dependency Installation**: PyTorch and Demucs installed via pip on first launch (~2GB)
- **Model Storage**: `~/Library/Application Support/severance/models/` (~300MB on first run)
- **Temp Output**: System temp directory for processing

## App Bundle Structure

```
severance.app/
  Contents/
    MacOS/
      severance (Swift executable, ~5MB)
    Resources/
      demucs_wrapper.py (Python wrapper script)
      Assets.xcassets
      Preview Content
```

## Entitlements

The app requires these sandbox entitlements:

- `com.apple.security.files.user-selected.read-write` - Access dropped audio files
- `com.apple.security.temporary-exception.files.absolute-path.read-write` - Write to /tmp/ for processing
- `com.apple.security.network.client` - Download dependencies and model on first run
