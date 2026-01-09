# Blyncr

A lightweight macOS menu bar app for controlling Embrava Blync USB status lights. Set your availability status with a click or keyboard shortcut.

![macOS](https://img.shields.io/badge/macOS-13.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/License-MIT-green)

<img src="docs/screenshot.png" width="300" alt="Blyncr menu bar interface">

## Features

- **Menu Bar Native** - Lives in your menu bar, not your dock
- **Instant Status Changes** - One click or keyboard shortcut to update your light
- **Customizable Statuses** - Define your own status names, colors, and shortcuts
- **Screen Lock Integration** - Automatically sets status when you lock/unlock your Mac
- **Multi-Device Support** - Control multiple Blync lights simultaneously
- **Hot Plug Support** - Devices detected automatically when connected

## Installation

### Download

Grab the latest DMG from the [Releases](../../releases) page.

### Manual Install

1. Open the DMG
2. Drag **Blyncr** to Applications
3. Launch from Applications
4. Grant USB access when prompted (required for hardware control)

## Usage

Click the menu bar icon to:
- Select a status (Do Not Disturb, Busy, Available, Off)
- Access Settings to customize statuses and shortcuts
- View connected devices

### Default Keyboard Shortcuts

| Shortcut | Status |
|----------|--------|
| `Cmd+1` | Do Not Disturb (Red) |
| `Cmd+2` | Busy (Orange) |
| `Cmd+3` | Available (Green) |
| `Cmd+0` | Off |

*Shortcuts are customizable in Settings.*

## Requirements

- macOS 13.0 (Ventura) or later
- Embrava Blync USB light (V30, V40, Lumena, or Wireless models)

## Building from Source

```bash
# Clone the repo
git clone https://github.com/c0pp3rt0p/Blyncr.git
cd Blyncr

# Open in Xcode
open BlyncLightMenuApp.xcodeproj

# Build and run (Cmd+R)
```

### Architecture Notes

The app uses an Objective-C++ wrapper to interface with the Embrava C++ SDK. This handles the C++ name mangling that would otherwise prevent direct Swift integration.

```
Swift UI -> StatusViewModel -> BlyncWrapper (Obj-C++) -> Embrava SDK
```

## Release Process

```bash
# Full release (build, create DMG, tag, upload)
./scripts/release.sh --minor

# Create GitHub release
./scripts/github-release.sh --version 2.2.0
```

## License

MIT License - see [LICENSE](LICENSE) for details.

## Acknowledgments

- [Embrava](https://embrava.com/) for the Blync SDK
