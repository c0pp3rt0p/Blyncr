//
//  DevicesView.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI

/// Displays information about connected Blync devices
struct DevicesView: View {
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    @ObservedObject var viewModel: StatusViewModel
    @State private var editingDeviceId: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                Text("Connected Devices")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Button(action: {
                    viewModel.discoverDevices()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Refresh devices")
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            if viewModel.availableDevices.isEmpty {
                // No devices found
                noDevicesView
            } else {
                // Device list
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(Array(viewModel.availableDevices.enumerated()), id: \.element.uniqueId) { index, device in
                            deviceCard(device: device, index: index)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            // Clear any active editing when clicking outside
            editingDeviceId = nil
        }
    }
    
    // MARK: - No Devices View
    
    private var noDevicesView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "cable.connector.horizontal")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Devices Found")
                    .font(.title2)
                    .fontWeight(.medium)
                
                Text("Connect a Blync USB LED device to get started")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
    
    // MARK: - Device Card
    
    private func deviceCard(device: BlyncDevice, index: Int) -> some View {
        DeviceCardView(
            device: device,
            index: index,
            deviceNicknameManager: deviceNicknameManager,
            viewModel: viewModel,
            editingDeviceId: $editingDeviceId
        )
    }
    
}

// MARK: - Device Card View

/// Individual device card with nickname editing functionality
struct DeviceCardView: View {
    let device: BlyncDevice
    let index: Int
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    @ObservedObject var viewModel: StatusViewModel
    @Binding var editingDeviceId: String?
    
    @FocusState private var isTextFieldFocused: Bool
    @State private var localText: String = ""
    
    private var isThisDeviceBeingEdited: Bool {
        editingDeviceId == device.uniqueIdString
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Device info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        // Always-visible nickname text field
                        TextField("Add a friendly name for this device", text: $localText)
                        .textFieldStyle(.plain)
                        .font(.headline)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            commitChanges()
                        }
                        .onChange(of: isTextFieldFocused) { oldValue, newValue in
                            if newValue {
                                // Gained focus - mark as editing
                                editingDeviceId = device.uniqueIdString
                            } else if oldValue && !newValue {
                                // Lost focus - commit changes with delay to prevent rapid state changes
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                    if editingDeviceId == device.uniqueIdString {
                                        commitChanges()
                                    }
                                }
                            }
                        }
                        .onChange(of: editingDeviceId) { oldValue, newValue in
                            // If this device is no longer being edited, clear focus
                            if oldValue == device.uniqueIdString && newValue != device.uniqueIdString {
                                isTextFieldFocused = false
                            }
                        }
                        .onAppear {
                            // Initialize local text with current nickname
                            localText = deviceNicknameManager.getNickname(for: device) ?? ""
                        }
                        
                        // Always show technical name and ID as subtitle
                        Text("\(device.displayName) (\(device.uniqueIdString))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Status badge
                    if viewModel.selectedDeviceIndex == index {
                        Text("Active")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.1))
                            .clipShape(Capsule())
                    } else {
                        Text("Available")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
            }
            
            // Select button (if not already selected)
            if viewModel.selectedDeviceIndex != index {
                Button("Select") {
                    viewModel.selectDevice(device.index)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(viewModel.selectedDeviceIndex == index ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .help("Device Type: \(device.type) • Connection: USB")
        .onChange(of: deviceNicknameManager.getNickname(for: device)) { oldValue, newValue in
            // Update local text if nickname changes externally (e.g., from settings)
            if !isTextFieldFocused {
                localText = newValue ?? ""
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func commitChanges() {
        let trimmedText = localText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Only update if there's actually a change to prevent unnecessary state updates
        let currentNickname = deviceNicknameManager.getNickname(for: device) ?? ""
        if trimmedText != currentNickname {
            deviceNicknameManager.setNickname(for: device, nickname: trimmedText)
        }
        
        // Update local text to match what was actually stored (handles empty case)
        localText = deviceNicknameManager.getNickname(for: device) ?? ""
        
        // Clear editing state with slight delay to prevent ViewBridge conflicts
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            if editingDeviceId == device.uniqueIdString {
                editingDeviceId = nil
            }
        }
    }
}