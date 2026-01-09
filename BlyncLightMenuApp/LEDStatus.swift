//
//  LEDStatus.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI
import AppKit

/// Represents a configurable LED status state with user-customizable properties
/// Each status defines a name, color, and enablement state that users can modify
struct LEDStatus: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    var name: String
    var colorComponents: ColorComponents
    var isEnabled: Bool
    var keyboardShortcut: KeyboardShortcut?
    
    /// Creates a new LED status
    /// - Parameters:
    ///   - name: Display name for the status (e.g., "Do Not Disturb")
    ///   - colorComponents: RGB color components for this status
    ///   - isEnabled: Whether this status is available in the menu (default: true)
    ///   - keyboardShortcut: Optional global keyboard shortcut (default: nil)
    init(name: String, colorComponents: ColorComponents, isEnabled: Bool = true, keyboardShortcut: KeyboardShortcut? = nil) {
        self.id = UUID()
        self.name = name
        self.colorComponents = colorComponents
        self.isEnabled = isEnabled
        self.keyboardShortcut = keyboardShortcut
    }
    
    /// Creates an LED status with a specific ID (for editing existing items)
    /// - Parameters:
    ///   - id: UUID to preserve existing status identity
    ///   - name: Display name for the status
    ///   - colorComponents: RGB color components for this status
    ///   - isEnabled: Whether this status is available in the menu
    ///   - keyboardShortcut: Optional global keyboard shortcut
    init(id: UUID, name: String, colorComponents: ColorComponents, isEnabled: Bool, keyboardShortcut: KeyboardShortcut? = nil) {
        self.id = id
        self.name = name
        self.colorComponents = colorComponents
        self.isEnabled = isEnabled
        self.keyboardShortcut = keyboardShortcut
    }
    
    /// SwiftUI Color representation for UI display
    var displayColor: Color {
        Color(.sRGB, 
              red: colorComponents.red, 
              green: colorComponents.green, 
              blue: colorComponents.blue)
    }
    
}