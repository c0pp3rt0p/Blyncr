//
//  PopoverContentView.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/6/25.
//

import SwiftUI

struct PopoverContentView: View {
    @ObservedObject var statusManager: LEDStatusManager
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    @ObservedObject var viewModel: StatusViewModel
    let onClose: () -> Void
    @Environment(\.openWindow) private var openWindow
    
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0"
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Header
            HStack {
                Text("Blync Status")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: {
                    openSettingsWindow()
                    onClose()
                }) {
                    Image(systemName: "gearshape")
                        .font(.subheadline)
                }
                .buttonStyle(.borderless)
                .help("Settings")
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            
            Divider()
            
            // Status Selection
            VStack(alignment: .leading, spacing: 8) {
                
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(statusManager.enabledStates, id: \.id) { status in
                        StatusButton(
                            status: status,
                            isSelected: viewModel.currentStatus?.id == status.id,
                            action: {
                                viewModel.setStatus(status)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
            
            Divider()
            
            // Device Selection
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Devices")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button(action: {
                        viewModel.discoverDevices()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    .help("Refresh device list")
                }
                .padding(.horizontal)
                
                if viewModel.availableDevices.isEmpty {
                    Text("No devices found")
                        .foregroundColor(.secondary)
                        .font(.caption)
                        .padding(.horizontal)
                        .padding(.vertical, 4)
                } else {
                    VStack(spacing: 4) {
                        ForEach(Array(viewModel.availableDevices.enumerated()), id: \.offset) { index, device in
                            DeviceRow(
                                device: device,
                                deviceNicknameManager: deviceNicknameManager,
                                isSelected: viewModel.selectedDeviceIndex == index,
                                action: {
                                    viewModel.selectDevice(UInt8(index))
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            Divider()
            
            // Bottom Actions
            HStack {
                Text("v\(appVersion)")
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.7))
                    .help("App Version")
                
                Spacer()
                
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .frame(width: 285)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - Private Methods
    
    /// Opens the settings window and ensures it comes to the front
    private func openSettingsWindow() {
        // First try to open the window (in case it doesn't exist)
        openWindow(id: "settings")
        
        // Then explicitly bring it to the front
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            bringSettingsWindowToFront()
        }
    }
    
    /// Brings the settings window to front and center, ensuring it's visible above other windows
    private func bringSettingsWindowToFront() {
        // Find the settings window specifically
        if let settingsWindow = NSApplication.shared.windows.first(where: { window in
            window.identifier?.rawValue == "settings" || 
            window.title == "Settings"
        }) {
            // Bring window to front and activate the application
            settingsWindow.makeKeyAndOrderFront(nil)
            settingsWindow.center()
            NSApplication.shared.activate(ignoringOtherApps: true)
        } else {
            // If we can't find the specific window, activate the app anyway
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
    }
}

// MARK: - Status Button

struct StatusButton: View {
    let status: LEDStatus
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "circle.fill")
                    .foregroundColor(status.displayColor)
                    .font(.system(size: 12))
                
                Text(status.name)
                    .font(.caption)
                    .lineLimit(1)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                        .font(.caption2)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color(NSColor.controlBackgroundColor).opacity(0.001))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .help(tooltipText)
    }
    
    private var tooltipText: String {
        if let shortcut = status.keyboardShortcut {
            return "\(status.name) (\(shortcut.displayString))"
        } else {
            return status.name
        }
    }
}

// MARK: - Device Row

struct DeviceRow: View {
    let device: BlyncDevice
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "usb")
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .font(.caption)
                
                Text(deviceNicknameManager.getDisplayName(for: device))
                    .font(.caption)
                    .lineLimit(1)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                        .font(.caption2)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color(NSColor.controlBackgroundColor).opacity(0.001))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .help("\(deviceNicknameManager.getDisplayName(for: device))\nTechnical Name: \(device.displayName)\nID: \(device.uniqueIdString)")
    }
}