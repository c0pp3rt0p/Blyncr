//
//  LEDStatusListView.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI

/// Master/detail view for managing LED status configurations
struct LEDStatusListView: View {
    @ObservedObject var statusManager: LEDStatusManager
    @State private var selectedStatusID: UUID?
    @State private var isAddingNewItem = false
    @State private var showingRestoreDefaultsConfirmation = false
    
    // New item state (only used during creation)
    @State private var newItemName = ""
    @State private var newItemColor = Color.gray
    @State private var newItemEnabled = true
    @State private var newItemShortcut: KeyboardShortcut?
    
    var body: some View {
        VStack(spacing: 0) {
            // Main content area
            HStack(spacing: 0) {
                // Master list
                masterListView
                    .frame(minWidth: 250)
                
                Divider()
                
                // Detail view (placeholder for now)
                detailView
                    .frame(minWidth: 300)
            }
            
            Divider()
            
            // Bottom toolbar
            toolbar
                .padding(8)
        }
    }
    
    // MARK: - Master List View
    
    private var masterListView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Status")
                .font(.headline)
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 8)
            
            List(statusManager.availableStates, id: \.id, selection: isAddingNewItem ? .constant(selectedStatusID) : $selectedStatusID) { status in
                HStack {
                    Image(systemName: "square.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(status.displayColor, status.displayColor)
                        .frame(width: 16, height: 16)
                    
                    Text(status.name)
                    
                    Spacer()
                    
                    if !status.isEnabled {
                        Text("Disabled")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .tag(status.id)
                .foregroundColor(isAddingNewItem ? .secondary : .primary)
            }
            .disabled(isAddingNewItem)
        }
    }
    
    // MARK: - Detail View
    
    private var detailView: some View {
        VStack {
            if isAddingNewItem {
                newItemView
            } else if let selectedID = selectedStatusID,
               let selectedStatus = statusManager.availableStates.first(where: { $0.id == selectedID }) {
                selectedItemView(selectedStatus)
            } else {
                emptySelectionView
            }
        }
    }
    
    private var newItemView: some View {
        VStack(spacing: 20) {
            Text("Add New Status")
                .font(.headline)
            
            VStack(spacing: 16) {
                // Display Name Field
                VStack(alignment: .leading, spacing: 4) {
                    Text("Display Text:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("Enter status name", text: $newItemName)
                        .textFieldStyle(.roundedBorder)
                }
                
                // Color Picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("Color:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    ColorPicker("Select color", selection: $newItemColor, supportsOpacity: false)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // Enabled Toggle
                HStack {
                    Toggle("Enabled", isOn: $newItemEnabled)
                        .toggleStyle(.checkbox)
                    Spacer()
                }
                
                // Keyboard Shortcut Field
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keyboard Shortcut (Optional):")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    HStack {
                        KeyboardShortcutField(shortcut: $newItemShortcut) { shortcut in
                            validateShortcut(shortcut, excludingID: nil)
                        }
                        .frame(maxWidth: 170)
                        .id("new-item-shortcut")
                        
                        Spacer()
                    }
                }
                
                // Add/Cancel Buttons
                HStack {
                    Button("Cancel") {
                        cancelAddingNewItem()
                    }
                    .keyboardShortcut(.cancelAction)
                    
                    Spacer()
                    
                    Button("Add") {
                        saveNewItem()
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(newItemName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .padding()
    }
    
    private func selectedItemView(_ status: LEDStatus) -> some View {
        VStack(spacing: 20) {
            VStack(spacing: 16) {
                // Display Name Field - directly bound with auto-save
                VStack(alignment: .leading, spacing: 4) {
                    Text("Display Text:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("Enter status name", text: Binding(
                        get: { status.name },
                        set: { newName in
                            updateStatusName(status, newName: newName)
                        }
                    ))
                    .textFieldStyle(.roundedBorder)
                }
                
                // Color Picker - directly bound with auto-save
                VStack(alignment: .leading, spacing: 4) {
                    Text("Color:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    ColorPicker("Select color", selection: Binding(
                        get: { status.displayColor },
                        set: { newColor in
                            updateStatusColor(status, newColor: newColor)
                        }
                    ), supportsOpacity: false)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // Enabled Toggle - directly bound with auto-save
                HStack {
                    Toggle("Enabled", isOn: Binding(
                        get: { status.isEnabled },
                        set: { newEnabled in
                            updateStatusEnabled(status, newEnabled: newEnabled)
                        }
                    ))
                    .toggleStyle(.checkbox)
                    Spacer()
                }
                
                // Keyboard Shortcut Field - directly bound with auto-save
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keyboard Shortcut (Optional):")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    HStack {
                        KeyboardShortcutField(shortcut: Binding(
                            get: { status.keyboardShortcut },
                            set: { newShortcut in
                                updateStatusShortcut(status, newShortcut: newShortcut)
                            }
                        )) { shortcut in
                            validateShortcut(shortcut, excludingID: status.id)
                        }
                        .frame(maxWidth: 170)
                        .id("shortcut-\(status.id)")
                        
                        Spacer()
                    }
                }
            }
        }
        .padding()
    }
    
    private var emptySelectionView: some View {
        GeometryReader { geometry in
            VStack {
                Spacer(minLength: geometry.size.height * 0.3)
                Image(systemName: "lightbulb")
                    .font(.system(size: 48))
                    .foregroundColor(.secondary)
                Text("Select a status item")
                    .font(.title2)
                    .foregroundColor(.secondary)
                Spacer(minLength: geometry.size.height * 0.3)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
    
    // MARK: - Toolbar
    
    private var toolbar: some View {
        HStack {
            // Add button
            Button(action: addNewStatus) {
                Image(systemName: "plus")
            }
            .disabled(isAddingNewItem)
            .help("Add new status")
            
            // Remove button
            Button(action: removeSelectedStatus) {
                Image(systemName: "minus")
            }
            .disabled(!canRemove)
            .help("Remove selected status")
            
            Spacer()
                .frame(width: 16)
            
            // Move up button
            Button(action: moveSelectedUp) {
                Image(systemName: "arrow.up")
            }
            .disabled(!canMoveUp)
            .help("Move up")
            
            // Move down button
            Button(action: moveSelectedDown) {
                Image(systemName: "arrow.down")
            }
            .disabled(!canMoveDown)
            .help("Move down")
            
            Spacer()
            
            // Restore defaults button
            Button("Restore Defaults") {
                showingRestoreDefaultsConfirmation = true
            }
            .disabled(isAddingNewItem)
            .help("Restore default status items")
        }
        .alert("Restore Default Settings?", isPresented: $showingRestoreDefaultsConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Restore Defaults", role: .destructive) {
                restoreDefaults()
            }
        } message: {
            Text("This will replace all current status configurations with the default settings. This action cannot be undone.")
        }
    }
    
    // MARK: - Button State Computed Properties
    
    private var selectedIndex: Int? {
        guard let selectedID = selectedStatusID else { return nil }
        return statusManager.availableStates.firstIndex { $0.id == selectedID }
    }
    
    private var canRemove: Bool {
        selectedStatusID != nil && statusManager.availableStates.count > 1
    }
    
    private var canMoveUp: Bool {
        guard let index = selectedIndex else { return false }
        return index > 0
    }
    
    private var canMoveDown: Bool {
        guard let index = selectedIndex else { return false }
        return index < statusManager.availableStates.count - 1
    }
    
    
    // MARK: - Auto-save Methods
    
    private func updateStatusName(_ status: LEDStatus, newName: String) {
        guard let index = statusManager.availableStates.firstIndex(where: { $0.id == status.id }) else { return }
        
        let updatedStatus = LEDStatus(
            id: status.id,
            name: newName.trimmingCharacters(in: .whitespacesAndNewlines),
            colorComponents: status.colorComponents,
            isEnabled: status.isEnabled,
            keyboardShortcut: status.keyboardShortcut
        )
        
        statusManager.updateState(at: index, with: updatedStatus)
    }
    
    private func updateStatusColor(_ status: LEDStatus, newColor: Color) {
        guard let index = statusManager.availableStates.firstIndex(where: { $0.id == status.id }) else { return }
        
        let nsColor = NSColor(newColor)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        nsColor.usingColorSpace(.sRGB)?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        let colorComponents = ColorComponents(
            red: Double(red),
            green: Double(green),
            blue: Double(blue)
        )
        
        let updatedStatus = LEDStatus(
            id: status.id,
            name: status.name,
            colorComponents: colorComponents,
            isEnabled: status.isEnabled,
            keyboardShortcut: status.keyboardShortcut
        )
        
        statusManager.updateState(at: index, with: updatedStatus)
    }
    
    private func updateStatusEnabled(_ status: LEDStatus, newEnabled: Bool) {
        guard let index = statusManager.availableStates.firstIndex(where: { $0.id == status.id }) else { return }
        
        let updatedStatus = LEDStatus(
            id: status.id,
            name: status.name,
            colorComponents: status.colorComponents,
            isEnabled: newEnabled,
            keyboardShortcut: status.keyboardShortcut
        )
        
        statusManager.updateState(at: index, with: updatedStatus)
    }
    
    private func updateStatusShortcut(_ status: LEDStatus, newShortcut: KeyboardShortcut?) {
        guard let index = statusManager.availableStates.firstIndex(where: { $0.id == status.id }) else { return }
        
        let updatedStatus = LEDStatus(
            id: status.id,
            name: status.name,
            colorComponents: status.colorComponents,
            isEnabled: status.isEnabled,
            keyboardShortcut: newShortcut
        )
        
        statusManager.updateState(at: index, with: updatedStatus)
    }
    
    // MARK: - Actions
    
    private func addNewStatus() {
        // Clear selection and enter new item mode
        selectedStatusID = nil
        newItemName = "New Status"
        newItemColor = Color.gray
        newItemEnabled = true
        newItemShortcut = nil
        isAddingNewItem = true
    }
    
    private func removeSelectedStatus() {
        guard let index = selectedIndex else { return }
        statusManager.removeState(at: index)
        selectedStatusID = nil
    }
    
    private func moveSelectedUp() {
        guard let index = selectedIndex, index > 0 else { return }
        statusManager.moveState(from: index, to: index - 1)
    }
    
    private func moveSelectedDown() {
        guard let index = selectedIndex, index < statusManager.availableStates.count - 1 else { return }
        statusManager.moveState(from: index, to: index + 1)
    }
    
    private func cancelAddingNewItem() {
        isAddingNewItem = false
        newItemName = ""
        newItemColor = Color.gray
        newItemEnabled = true
        newItemShortcut = nil
    }
    
    private func saveNewItem() {
        // Convert SwiftUI Color back to ColorComponents
        let nsColor = NSColor(newItemColor)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        nsColor.usingColorSpace(.sRGB)?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        
        let colorComponents = ColorComponents(
            red: Double(red),
            green: Double(green),
            blue: Double(blue)
        )
        
        let newStatus = LEDStatus(
            name: newItemName.trimmingCharacters(in: .whitespacesAndNewlines),
            colorComponents: colorComponents,
            isEnabled: newItemEnabled,
            keyboardShortcut: newItemShortcut
        )
        
        statusManager.addState(newStatus)
        
        // Select the newly added item and exit add mode
        selectedStatusID = newStatus.id
        isAddingNewItem = false
    }
    
    private func restoreDefaults() {
        let defaults = LEDStatusManager.createDefaultStates()
        statusManager.availableStates = defaults
        selectedStatusID = nil
    }
    
    // MARK: - Shortcut Validation
    
    /// Validates a keyboard shortcut for conflicts with existing status shortcuts
    /// - Parameters:
    ///   - shortcut: The shortcut to validate
    ///   - excludingID: ID of status to exclude from conflict check (when editing existing status)
    /// - Returns: Error message if conflict found, nil otherwise
    private func validateShortcut(_ shortcut: KeyboardShortcut, excludingID: UUID?) -> String? {
        // Check for conflicts with other status shortcuts
        for status in statusManager.enabledStates {
            // Skip the status we're currently editing
            if status.id == excludingID { continue }
            
            // Check if shortcut conflicts
            if let existingShortcut = status.keyboardShortcut,
               existingShortcut.modifierFlags == shortcut.modifierFlags && 
               existingShortcut.keyCode == shortcut.keyCode {
                return "Shortcut conflicts with '\(status.name)' status"
            }
        }
        
        return nil
    }
}