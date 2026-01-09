# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

BlyncLightMenuApp is a macOS menu bar application that controls Embrava Blync USB lights to indicate user status (Do Not Disturb, Busy, Available, Off). The app integrates with macOS screen lock/unlock events and provides a simple menu bar interface with keyboard shortcuts.

## Architecture

### Core Components

- **BlyncLightMenuAppApp.swift**: Main app entry point with SwiftUI MenuBarExtra interface and StatusViewModel for state management
- **StatusViewModel**: ObservableObject that manages current light color state, global hotkeys, device management, and screen lock/unlock event handling
- **LEDStatusManager**: Data manager for user-configurable LED status states with JSON persistence via AppStorage
- **SettingsWindow.swift**: Tabbed settings interface for configuring LED statuses and device management
- **AppDelegate.swift**: Handles app lifecycle events and initializes USB device discovery
- **BlyncWrapper (Objective-C++)**: Bridge between Swift and the C++ Embrava SDK

### USB Hardware Integration

The app uses the Embrava SDK through a custom Objective-C++ wrapper due to C++ name mangling issues:

- **libblynclightcontrol.a**: Precompiled Embrava SDK library
- **blynclightcontrol.h**: SDK header with device constants and function prototypes  
- **BlyncWrapper.h/.mm**: Objective-C++ wrapper that exposes SDK functions to Swift
- **BlyncLightMenu-Bridging-Header.h**: Swift-Objective-C bridge configuration

### Key Technical Details

1. **USB Permissions**: Requires `com.apple.security.device.usb` entitlement for hardware access
2. **Screen Event Monitoring**: Uses DistributedNotificationCenter to listen for macOS screen lock/unlock events
3. **Color Management**: Converts SwiftUI Color to RGB values for hardware control
4. **Menu Bar Integration**: Uses MenuBarExtra with automatic styling and keyboard shortcuts (1-3, 0, q)

## Development Commands

### Building and Running
```bash
# Build and run in Xcode (primary development workflow)
# Use Xcode IDE for development - this is an Xcode project

# Command line builds (for automation)
xcodebuild -scheme Blyncr -configuration Debug build
xcodebuild -scheme Blyncr -configuration Release build

# Manual installer creation
./create-installer.sh

# Automated release process with scripts
./scripts/release.sh           # Full release pipeline
./scripts/build-app.sh        # Build only
./scripts/create-dmg.sh       # Create DMG installer
./scripts/upload-to-s3.sh     # Upload to S3
```

### Key Development Notes

1. **SDK Integration**: The C++ SDK requires Objective-C++ wrapper (.mm files) due to name mangling
2. **Device Discovery**: Use `nm -gU` command on the library to inspect mangled function names  
3. **USB Entitlements**: App sandbox must include USB device access permissions (see BlyncLightMenuApp.entitlements)
4. **Menu Bar Behavior**: App is configured to hide dock icon and run as menu bar only app
5. **Global Hotkeys**: Uses Carbon Event Manager API for system-wide keyboard shortcuts
6. **Multi-Device Support**: Handles device hot plug/unplug events with 0.5s delay for system recognition
7. **State Persistence**: User settings saved via SwiftUI @AppStorage with JSON serialization

## Project Structure

```
BlyncLightMenuApp/
├── BlyncLightMenuApp.xcodeproj/     # Xcode project configuration
├── BlyncLightMenuApp/
│   ├── BlyncLightMenuAppApp.swift   # Main app and UI
│   ├── StatusViewModel (in main)    # Core state management
│   ├── LEDStatusManager.swift       # Data persistence layer
│   ├── SettingsWindow.swift         # Settings UI
│   ├── AppDelegate.swift            # App lifecycle
│   ├── BlyncLightMenuApp.entitlements # USB access permissions
│   ├── lib/
│   │   ├── BlyncWrapper.h/.mm       # Objective-C++ SDK bridge  
│   │   ├── blynclightcontrol.h      # Embrava SDK header
│   │   └── libblynclightcontrol.a   # Precompiled SDK library
│   └── BlyncLightMenu-Bridging-Header.h
├── scripts/                         # Release automation scripts
│   ├── release.sh                   # Full release pipeline
│   ├── build-app.sh                 # Build automation
│   ├── create-dmg.sh                # DMG creation
│   └── upload-to-s3.sh              # S3 deployment
├── create-installer.sh              # Manual installer script
├── lambda/                          # Empty AWS Lambda placeholder
└── lib/                            # Empty CDK placeholder
```

## Default Status Configuration

- **Do Not Disturb**: Red (RGB: 255, 0, 0)
- **Busy**: Orange (RGB: 255, 128, 0)  
- **Available**: Green (RGB: 0, 255, 0)
- **Off**: Black (RGB: 0, 0, 0)

*Note: Status names, colors, and keyboard shortcuts are now user-configurable through the Settings window.*

## Hardware Requirements

- Embrava Blync USB light device (supports V30, V40, Lumena series, Wireless variants, legacy TenX models)
- macOS 13.0+ (required for MenuBarExtra)
- USB access entitlements for hardware communication
- App must be granted USB device access permissions

## Release Process

The project includes automated release scripts in the `scripts/` directory:

1. **Development**: Build and test in Xcode
2. **Release**: Run `./scripts/release.sh` for full pipeline (build → DMG → S3 upload)
3. **Manual**: Use `./create-installer.sh` for one-off DMG creation