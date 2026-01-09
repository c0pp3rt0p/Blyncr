//
//  DeviceNicknameManager.swift
//  BlyncLightMenuApp
//

import SwiftUI
import Foundation

/// Manages friendly nicknames for Blync devices with persistent storage
///
/// This manager provides a simple interface for associating user-friendly nicknames
/// with physical Blync devices based on their unique hardware identifiers. Nicknames
/// are persisted using UserDefaults and automatically restored when devices are
/// rediscovered after being disconnected.
///
/// **Key Features:**
/// - Maps device unique IDs to custom user-friendly names
/// - Persists nicknames across app launches using @AppStorage
/// - Thread-safe operations with @MainActor
/// - Automatic fallback to device technical name if no nickname exists
class DeviceNicknameManager: ObservableObject {
    
    /// Dictionary mapping device unique ID strings to user-assigned nicknames
    @AppStorage("deviceNicknames") private var nicknamesData: Data = Data()
    
    /// In-memory cache of nicknames for performance
    @Published private var nicknames: [String: String] = [:]
    
    init() {
        loadNicknames()
    }
    
    /// Sets a friendly nickname for a specific device
    /// - Parameters:
    ///   - device: The BlyncDevice to assign a nickname to
    ///   - nickname: The user-friendly nickname (empty string removes nickname)
    @MainActor
    func setNickname(for device: BlyncDevice, nickname: String) {
        let trimmedNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedNickname.isEmpty {
            // Remove nickname if empty
            nicknames.removeValue(forKey: device.uniqueIdString)
        } else {
            // Set nickname
            nicknames[device.uniqueIdString] = trimmedNickname
        }
        
        saveNicknames()
    }
    
    /// Gets the friendly nickname for a device, or returns nil if none exists
    /// - Parameter device: The BlyncDevice to get nickname for
    /// - Returns: The user-assigned nickname, or nil if no nickname exists
    func getNickname(for device: BlyncDevice) -> String? {
        return nicknames[device.uniqueIdString]
    }
    
    /// Gets the display name for a device (nickname if available, otherwise technical name with ID)
    /// - Parameter device: The BlyncDevice to get display name for
    /// - Returns: User nickname if set, otherwise the device's technical displayName with ID in format "DeviceName (ID)"
    func getDisplayName(for device: BlyncDevice) -> String {
        return nicknames[device.uniqueIdString] ?? "\(device.displayName) (\(device.uniqueIdString))"
    }
    
    /// Removes the nickname for a specific device
    /// - Parameter device: The BlyncDevice to remove nickname from
    @MainActor
    func removeNickname(for device: BlyncDevice) {
        nicknames.removeValue(forKey: device.uniqueIdString)
        saveNicknames()
    }
    
    /// Removes all stored device nicknames
    @MainActor
    func clearAllNicknames() {
        nicknames.removeAll()
        saveNicknames()
    }
    
    // MARK: - Private Methods
    
    /// Loads nicknames from persistent storage
    private func loadNicknames() {
        guard !nicknamesData.isEmpty else {
            nicknames = [:]
            return
        }
        
        do {
            nicknames = try JSONDecoder().decode([String: String].self, from: nicknamesData)
        } catch {
            nicknames = [:]
        }
    }
    
    /// Saves nicknames to persistent storage
    private func saveNicknames() {
        do {
            nicknamesData = try JSONEncoder().encode(nicknames)
        } catch {
            // Silently fail - user will see missing nicknames next launch
        }
    }
}