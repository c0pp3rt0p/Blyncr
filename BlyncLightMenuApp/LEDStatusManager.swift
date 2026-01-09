//
//  LEDStatusManager.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI

extension Notification.Name {
    static let ledShortcutsChanged = Notification.Name("ledShortcutsChanged")
}

/// Data manager for user-configurable LED status states
/// 
/// This ObservableObject provides centralized management of LED status configurations, handling:
/// - **Data Persistence**: Automatic JSON serialization to AppStorage for settings preservation
/// - **CRUD Operations**: Complete create, read, update, delete functionality for LED statuses
/// - **State Filtering**: Separates enabled states for UI display from disabled states  
/// - **Ordering Support**: Allows user customization of status order in menus
/// - **Default Configuration**: Provides sensible defaults on first app launch
/// 
/// **Architecture Notes:**
/// - Follows Single Responsibility Principle - purely data management without UI concerns
/// - Uses NotificationCenter to communicate changes to StatusViewModel for hotkey updates
/// - Maintains referential integrity through UUID-based status identification
/// - Designed for thread-safe access from main queue only
/// 
/// **Default LED States:**
/// - Do Not Disturb (Red)
/// - Busy (Orange) 
/// - Available (Green)
/// - Off (Black)
final class LEDStatusManager: ObservableObject {
    @Published var availableStates: [LEDStatus] = []
    @AppStorage("customLEDStates") private var savedStatesData: Data = Data()
    
    init() {
        loadStates()
    }
    
    // MARK: - State Management
    
    /// Loads LED status states from persistent storage or creates defaults on first run
    /// Uses JSONDecoder to deserialize states from AppStorage, falling back to default states
    /// if no saved data exists or decoding fails
    private func loadStates() {
        if let decoded = try? JSONDecoder().decode([LEDStatus].self, from: savedStatesData), 
           !decoded.isEmpty {
            availableStates = decoded
        } else {
            // First run or corrupted data - create default states
            availableStates = Self.createDefaultStates()
            saveStates()
        }
    }
    
    /// Saves current state list to persistent storage and notifies observers of changes
    /// Uses JSONEncoder to serialize states to AppStorage and posts notification for hotkey updates
    private func saveStates() {
        if let encoded = try? JSONEncoder().encode(availableStates) {
            savedStatesData = encoded
            // Notify StatusViewModel to update global hotkey registrations
            NotificationCenter.default.post(name: .ledShortcutsChanged, object: nil)
        }
    }
    
    /// Creates the default LED status states matching current app behavior
    /// - Returns: Array of default LED statuses in display order
    static func createDefaultStates() -> [LEDStatus] {
        return [
            LEDStatus(name: "Do Not Disturb", 
                     colorComponents: ColorComponents(red: 1.0, green: 0.0, blue: 0.0)),
            LEDStatus(name: "Busy", 
                     colorComponents: ColorComponents(red: 1.0, green: 0.5, blue: 0.0)),
            LEDStatus(name: "Available", 
                     colorComponents: ColorComponents(red: 0.0, green: 1.0, blue: 0.0)),
            LEDStatus(name: "Off", 
                     colorComponents: ColorComponents(red: 0.0, green: 0.0, blue: 0.0))
        ]
    }
    
    // MARK: - User Operations
    
    /// Moves a status from one position to another in the list
    /// - Parameters:
    ///   - from: Source index
    ///   - to: Destination index
    func moveState(from: Int, to: Int) {
        guard from < availableStates.count && to <= availableStates.count else { return }
        availableStates.move(fromOffsets: IndexSet([from]), toOffset: to)
        saveStates()
    }
    
    /// Adds a new LED status to the end of the list
    /// - Parameter state: LED status to add
    func addState(_ state: LEDStatus) {
        availableStates.append(state)
        saveStates()
    }
    
    /// Removes a status at the specified index
    /// - Parameter index: Index of status to remove
    func removeState(at index: Int) {
        guard index < availableStates.count else { return }
        availableStates.remove(at: index)
        saveStates()
    }
    
    /// Updates an existing LED status at the specified index
    /// - Parameters:
    ///   - index: Zero-based index of the status to update
    ///   - state: New LED status configuration with updated properties
    func updateState(at index: Int, with state: LEDStatus) {
        guard index < availableStates.count else { return }
        availableStates[index] = state
        saveStates()
    }
    
    /// Returns only enabled states for menu display
    /// - Returns: Filtered array of enabled LED statuses
    var enabledStates: [LEDStatus] {
        availableStates.filter(\.isEnabled)
    }
    
    /// Finds a status by its unique identifier
    /// - Parameter id: UUID of the status to find
    /// - Returns: LED status if found, nil otherwise
    func findStatus(by id: UUID) -> LEDStatus? {
        availableStates.first { $0.id == id }
    }
}