//
//  StatusBarController.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/6/25.
//

import SwiftUI
import AppKit
import Combine

class StatusBarController: ObservableObject {
    private var statusItem: NSStatusItem
    private var popover: NSPopover
    private var statusManager: LEDStatusManager
    private var deviceNicknameManager: DeviceNicknameManager
    private var viewModel: StatusViewModel
    private var cancellables = Set<AnyCancellable>()
    
    init(statusManager: LEDStatusManager, deviceNicknameManager: DeviceNicknameManager, viewModel: StatusViewModel) {
        self.statusManager = statusManager
        self.deviceNicknameManager = deviceNicknameManager
        self.viewModel = viewModel
        
        // Create status item in menu bar
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        // Create popover
        popover = NSPopover()
        popover.contentSize = NSSize(width: 300, height: 0) // Height will auto-size to content
        popover.behavior = .transient
        popover.animates = true
        
        setupStatusButton()
        setupPopoverContent()
    }
    
    private func setupStatusButton() {
        guard let button = statusItem.button else { return }
        
        // Set initial icon
        updateStatusIcon()
        
        // Set button action
        button.action = #selector(togglePopover(_:))
        button.target = self
        
        // Listen for status changes to update icon
        viewModel.$currentColor.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateStatusIcon()
            }
        }
        .store(in: &cancellables)
    }
    
    private func setupPopoverContent() {
        let contentView = PopoverContentView(
            statusManager: statusManager,
            deviceNicknameManager: deviceNicknameManager,
            viewModel: viewModel,
            onClose: { [weak self] in
                self?.closePopover()
            }
        )
        
        popover.contentViewController = NSHostingController(rootView: contentView)
    }
    
    private func updateStatusIcon() {
        guard let button = statusItem.button else { return }
        
        // Use SF Symbol with palette rendering to match original MenuBarExtra exactly
        let config = NSImage.SymbolConfiguration(paletteColors: [
            NSColor(viewModel.currentColor), // Inner color (current status)
            NSColor.labelColor               // Outer frame color (adapts to light/dark mode)
        ])
        
        let image = NSImage(systemSymbolName: "square.inset.filled", accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        
        button.image = image
    }
    
    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }
    
    private func showPopover() {
        guard let button = statusItem.button else { return }
        
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
        
        // Activate app to bring popover to front
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        // Make popover window key to ensure proper focus handling
        DispatchQueue.main.async { [weak self] in
            self?.popover.contentViewController?.view.window?.makeKey()
        }
    }
    
    private func closePopover() {
        popover.performClose(nil)
    }
}

