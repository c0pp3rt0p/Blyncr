//
//  ColorComponents.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import Foundation

/// Represents RGB color components for LED hardware communication and data persistence
/// Values are normalized to 0.0-1.0 range for consistent color representation
struct ColorComponents: Codable, Equatable, Hashable {
    let red: Double
    let green: Double
    let blue: Double
    
    /// Creates color components with values clamped to valid 0.0-1.0 range
    /// - Parameters:
    ///   - red: Red component (0.0-1.0)
    ///   - green: Green component (0.0-1.0)
    ///   - blue: Blue component (0.0-1.0)
    init(red: Double, green: Double, blue: Double) {
        self.red = max(0.0, min(1.0, red))
        self.green = max(0.0, min(1.0, green))
        self.blue = max(0.0, min(1.0, blue))
    }
    
    /// Converts color components to hardware-ready RGB byte values (0-255)
    /// - Returns: Tuple of RGB byte values for hardware communication
    func toRGBBytes() -> (red: UInt8, green: UInt8, blue: UInt8) {
        return (
            red: UInt8(red * 255),
            green: UInt8(green * 255),
            blue: UInt8(blue * 255)
        )
    }
}