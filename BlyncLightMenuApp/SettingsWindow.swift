//
//  SettingsWindow.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI

/// Settings window with tabbed interface for configuring LED statuses and devices
struct SettingsWindow: View {
    @ObservedObject var statusManager: LEDStatusManager
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    @ObservedObject var viewModel: StatusViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedTab: SettingsTab = .general
    
    enum SettingsTab: String, CaseIterable {
        case general = "general"
        case devices = "devices"
        
        var title: String {
            switch self {
            case .general: return "General"
            case .devices: return "Devices" 
            }
        }
        
        var icon: String {
            switch self {
            case .general: return "gear"
            case .devices: return "lightbulb.led"
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Custom toolbar-style tab bar
            toolbarTabView
            
            Divider()
            
            // Content area
            Group {
                switch selectedTab {
                case .general:
                    LEDStatusListView(statusManager: statusManager)
                        .frame(maxHeight: .infinity)
                case .devices:
                    DevicesView(deviceNicknameManager: deviceNicknameManager, viewModel: viewModel)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(width: 600, height: 400)
        .navigationTitle("Settings")
    }
    
    // MARK: - Toolbar Tab View
    
    private var toolbarTabView: some View {
        HStack(spacing: 20) {
            ForEach(SettingsTab.allCases, id: \.rawValue) { tab in
                Button(action: {
                    selectedTab = tab
                }) {
                    VStack(spacing: 6) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                        
                        Text(tab.title)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(selectedTab == tab ? .accentColor : .secondary)
                    .frame(width: 70, height: 60)  // Fixed width for consistent sizing
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(selectedTab == tab ? Color.accentColor.opacity(0.1) : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.2), value: selectedTab)
            }
            
            Spacer()  // Push tabs to the left like in Mail
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(NSColor.windowBackgroundColor))
    }
}