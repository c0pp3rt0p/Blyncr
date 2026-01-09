//
//  KeyboardShortcut.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import Foundation
import Carbon
import SwiftUI

/// Represents a global keyboard shortcut with modifiers and key
struct KeyboardShortcut: Codable, Equatable, Hashable {
    let modifierFlags: UInt32
    let keyCode: UInt16
    let keyCharacter: String?
    
    /// Creates a keyboard shortcut from modifier flags and key code
    init(modifierFlags: UInt32, keyCode: UInt16, keyCharacter: String? = nil) {
        self.modifierFlags = modifierFlags
        self.keyCode = keyCode
        self.keyCharacter = keyCharacter
    }
    
    /// Checks if the shortcut has at least one modifier key
    var hasModifier: Bool {
        return modifierFlags != 0
    }
    
    /// Checks if this is likely a system shortcut that should be blocked
    var isSystemShortcut: Bool {
        // Common system shortcuts to avoid
        let cmdFlag = UInt32(cmdKey)
        let optionFlag = UInt32(optionKey)
        
        // Block common system shortcuts
        if modifierFlags == cmdFlag {
            switch keyCode {
            case 49: // Space (⌘Space - Spotlight)
                return true
            case 48: // Tab (⌘Tab - App Switcher)
                return true
            case 12: // Q (⌘Q - Quit)
                return true
            case 13: // W (⌘W - Close Window)
                return true
            default:
                break
            }
        }
        
        // Block ⌘⌥ + common keys (used by system)
        if modifierFlags == (cmdFlag | optionFlag) {
            switch keyCode {
            case 53: // Escape
                return true
            default:
                break
            }
        }
        
        return false
    }
    
    /// Human-readable description with Mac symbols
    var displayString: String {
        var parts: [String] = []
        
        // Add modifiers in standard Mac order: ⌃⌥⇧⌘
        if modifierFlags & UInt32(controlKey) != 0 {
            parts.append("⌃")
        }
        if modifierFlags & UInt32(optionKey) != 0 {
            parts.append("⌥")
        }
        if modifierFlags & UInt32(shiftKey) != 0 {
            parts.append("⇧")
        }
        if modifierFlags & UInt32(cmdKey) != 0 {
            parts.append("⌘")
        }
        
        // Always use key code mapping for accurate display
        parts.append(keyCodeToString(keyCode))
        
        return parts.joined()
    }
    
    /// Converts key codes to human-readable strings
    private func keyCodeToString(_ keyCode: UInt16) -> String {
        switch keyCode {
        // Function Keys F1-F19
        case 122: return "F1"
        case 120: return "F2"
        case 99: return "F3"
        case 118: return "F4"
        case 96: return "F5"
        case 97: return "F6"
        case 98: return "F7"
        case 100: return "F8"
        case 101: return "F9"
        case 109: return "F10"
        case 103: return "F11"
        case 111: return "F12"
        case 105: return "F13"
        case 107: return "F14"
        case 113: return "F15"
        case 106: return "F16"
        case 64: return "F17"
        case 79: return "F18"
        case 80: return "F19"
        
        // Navigation Keys
        case 53: return "⎋" // Escape
        case 36: return "↩︎" // Return/Enter
        case 76: return "⌤" // Enter (keypad)
        case 48: return "⇥" // Tab
        case 49: return "Space"
        case 51: return "⌫" // Delete/Backspace
        case 117: return "⌦" // Forward Delete
        case 123: return "←" // Left Arrow
        case 124: return "→" // Right Arrow
        case 125: return "↓" // Down Arrow
        case 126: return "↑" // Up Arrow
        case 115: return "↖︎" // Home
        case 119: return "↘︎" // End
        case 116: return "⇞" // Page Up
        case 121: return "⇟" // Page Down
        
        // Keypad Numbers
        case 82: return "0" // Keypad 0
        case 83: return "1" // Keypad 1
        case 84: return "2" // Keypad 2
        case 85: return "3" // Keypad 3
        case 86: return "4" // Keypad 4
        case 87: return "5" // Keypad 5
        case 88: return "6" // Keypad 6
        case 89: return "7" // Keypad 7
        case 91: return "8" // Keypad 8
        case 92: return "9" // Keypad 9
        
        // Keypad Operators
        case 65: return "." // Keypad Decimal
        case 67: return "×" // Keypad Multiply
        case 69: return "+" // Keypad Plus
        case 71: return "⌧" // Keypad Clear
        case 75: return "÷" // Keypad Divide
        case 78: return "−" // Keypad Minus
        case 81: return "=" // Keypad Equals
        
        // Letters A-Z
        case 0: return "A"
        case 11: return "B"
        case 8: return "C"
        case 2: return "D"
        case 14: return "E"
        case 3: return "F"
        case 5: return "G"
        case 4: return "H"
        case 34: return "I"
        case 38: return "J"
        case 40: return "K"
        case 37: return "L"
        case 46: return "M"
        case 45: return "N"
        case 31: return "O"
        case 35: return "P"
        case 12: return "Q"
        case 15: return "R"
        case 1: return "S"
        case 17: return "T"
        case 32: return "U"
        case 9: return "V"
        case 13: return "W"
        case 7: return "X"
        case 16: return "Y"
        case 6: return "Z"
        
        // Numbers 0-9
        case 29: return "0"
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 23: return "5"
        case 22: return "6"
        case 26: return "7"
        case 28: return "8"
        case 25: return "9"
        
        // Punctuation and Symbols
        case 27: return "−" // Minus/Hyphen
        case 24: return "=" // Equals
        case 33: return "[" // Left Bracket
        case 30: return "]" // Right Bracket
        case 42: return "\\" // Backslash
        case 39: return "'" // Quote
        case 41: return ";" // Semicolon
        case 47: return "." // Period
        case 43: return "," // Comma
        case 44: return "/" // Slash
        case 50: return "`" // Grave Accent/Backtick
        
        // Unknown key codes
        default: return "Key\(keyCode)"
        }
    }
    
    /// Unique identifier for hotkey registration
    var hotkeyID: Int32 {
        return Int32(keyCode) + Int32(modifierFlags)
    }
    
    /// Convert to SwiftUI KeyEquivalent for native menu shortcuts
    var keyEquivalent: KeyEquivalent? {
        guard let char = keyCharacter?.first else { return nil }
        return KeyEquivalent(Character(char.lowercased()))
    }
    
    /// Convert modifier flags to SwiftUI EventModifiers
    var eventModifiers: SwiftUI.EventModifiers {
        var modifiers = SwiftUI.EventModifiers()
        
        if modifierFlags & UInt32(cmdKey) != 0 {
            modifiers.insert(.command)
        }
        if modifierFlags & UInt32(optionKey) != 0 {
            modifiers.insert(.option)
        }
        if modifierFlags & UInt32(shiftKey) != 0 {
            modifiers.insert(.shift)
        }
        if modifierFlags & UInt32(controlKey) != 0 {
            modifiers.insert(.control)
        }
        
        return modifiers
    }
}