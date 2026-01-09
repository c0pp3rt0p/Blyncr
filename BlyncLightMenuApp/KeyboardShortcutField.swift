//
//  KeyboardShortcutField.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI
import Carbon

/// A text field that captures keyboard shortcuts and displays them with Mac symbols
struct KeyboardShortcutField: View {
    @Binding var shortcut: KeyboardShortcut?
    @State private var isRecording = false
    @State private var placeholderText = "Click to set shortcut"
    @State private var warningMessage: String?
    @Environment(\.isEnabled) private var isEnabled
    
    let onValidation: ((KeyboardShortcut) -> String?)?
    
    init(shortcut: Binding<KeyboardShortcut?>, onValidation: ((KeyboardShortcut) -> String?)? = nil) {
        self._shortcut = shortcut
        self.onValidation = onValidation
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Input field
            ZStack {
                // Background field - use native text field styling
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(NSColor.controlBackgroundColor))
                    .frame(height: 32)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color(NSColor.separatorColor), lineWidth: 1)
                    )
                
                // Content
                HStack {
                    if let shortcut = shortcut {
                        // Show shortcut with Mac symbols
                        Text(shortcut.displayString)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.primary)
                    } else {
                        // Placeholder text
                        Text(isRecording ? "Press any key combination..." : placeholderText)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Clear button - show when there's a value
                    if shortcut != nil {
                        Button(action: clearShortcut) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Clear shortcut")
                    }
                }
                .padding(.horizontal, 8)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if isEnabled && !isRecording {
                    startRecording()
                }
            }
            .onChange(of: isEnabled) { enabled in
                // When field gets disabled, stop recording and lose focus
                if !enabled && isRecording {
                    isRecording = false
                }
            }
            .background(ShortcutRecorder(isRecording: $isRecording, 
                                       isEnabled: isEnabled,
                                       onShortcut: handleNewShortcut,
                                       onRecordingChanged: handleRecordingChanged))
            
            // Warning message
            if let warning = warningMessage {
                Text(warning)
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
    }
    
    // MARK: - Actions
    
    private func startRecording() {
        isRecording = true
        warningMessage = nil
    }
    
    private func clearShortcut() {
        shortcut = nil
        warningMessage = nil
    }
    
    private func handleNewShortcut(_ newShortcut: KeyboardShortcut) {
        // Keep recording - don't set isRecording = false
        
        // Validate the shortcut
        if !newShortcut.hasModifier {
            warningMessage = "Shortcut must include at least one modifier key (⌘⌥⇧⌃)"
            return
        }
        
        if newShortcut.isSystemShortcut {
            warningMessage = "This shortcut is reserved by the system"
            return
        }
        
        // Custom validation
        if let validation = onValidation, let error = validation(newShortcut) {
            warningMessage = error
            return
        }
        
        // All good - set the shortcut and clear any warnings
        shortcut = newShortcut
        warningMessage = nil
    }
    
    /// Handle recording state changes from the NSView
    private func handleRecordingChanged(_ isRecording: Bool) {
        self.isRecording = isRecording
    }
}

/// NSViewRepresentable that handles the actual keyboard event capture
struct ShortcutRecorder: NSViewRepresentable {
    @Binding var isRecording: Bool
    let isEnabled: Bool
    let onShortcut: (KeyboardShortcut) -> Void
    let onRecordingChanged: (Bool) -> Void
    
    func makeNSView(context: Context) -> ShortcutRecorderView {
        let view = ShortcutRecorderView()
        view.onShortcut = onShortcut
        view.onRecordingChanged = onRecordingChanged
        return view
    }
    
    func updateNSView(_ nsView: ShortcutRecorderView, context: Context) {
        let wasRecording = nsView.isRecording
        nsView.isRecording = isRecording && isEnabled // Only record if enabled
        
        if isRecording && isEnabled && !wasRecording {
            // Started recording - set up event monitoring
            nsView.setupForRecording()
        } else if (!isRecording || !isEnabled) && wasRecording {
            // Stopped recording or disabled - clean up
            nsView.stopRecording()
        }
    }
    
}

/// NSView that captures keyboard events for shortcut recording
class ShortcutRecorderView: NSView {
    var isRecording = false {
        didSet {
            if !isRecording && oldValue {
                // When we stop recording, resign first responder
                DispatchQueue.main.async {
                    if self.window?.firstResponder == self {
                        self.window?.makeFirstResponder(nil)
                    }
                }
            }
        }
    }
    var onShortcut: ((KeyboardShortcut) -> Void)?
    var onRecordingChanged: ((Bool) -> Void)?
    
    private var eventMonitor: Any?
    private var clickMonitor: Any?
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        // Enable the native focus ring
        wantsLayer = true
        layer?.cornerRadius = 6
        focusRingType = .default
        
        // Make sure the view can be focused and redraws on focus changes
        needsDisplay = true
    }
    
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        
        // Set up for recording if needed
        if isRecording {
            setupForRecording()
        }
    }
    
    func setupForRecording() {
        DispatchQueue.main.async {
            if let window = self.window {
                window.makeFirstResponder(self)
                self.startGlobalEventMonitor()
                self.startClickMonitor()
            }
        }
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func drawFocusRingMask() {
        // Draw the focus ring mask to match our rounded rectangle
        let path = NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6)
        path.fill()
    }
    
    override var focusRingMaskBounds: NSRect {
        return bounds
    }
    
    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        if result {
            needsDisplay = true // Redraw to show focus ring
        }
        return result
    }
    
    override func resignFirstResponder() -> Bool {
        // Stop recording when we lose focus
        if isRecording {
            isRecording = false
            stopGlobalEventMonitor()
            onRecordingChanged?(false)
        }
        
        let result = super.resignFirstResponder()
        if result {
            needsDisplay = true // Redraw to hide focus ring
        }
        return result
    }
    
    override func keyDown(with event: NSEvent) {
        guard isRecording else {
            super.keyDown(with: event)
            return
        }
        
        handleKeyboardEvent(event)
    }
    
    private func handleKeyboardEvent(_ event: NSEvent) {
        // Convert NSEvent modifiers to Carbon modifier flags
        let nsModifiers = event.modifierFlags.intersection([.command, .option, .shift, .control])
        var carbonModifiers: UInt32 = 0
        
        if nsModifiers.contains(.command) {
            carbonModifiers |= UInt32(cmdKey)
        }
        if nsModifiers.contains(.option) {
            carbonModifiers |= UInt32(optionKey)
        }
        if nsModifiers.contains(.shift) {
            carbonModifiers |= UInt32(shiftKey)
        }
        if nsModifiers.contains(.control) {
            carbonModifiers |= UInt32(controlKey)
        }
        
        let keyCode = event.keyCode
        let keyCharacter = event.charactersIgnoringModifiers
        
        let shortcut = KeyboardShortcut(
            modifierFlags: carbonModifiers,
            keyCode: keyCode,
            keyCharacter: keyCharacter
        )
        
        onShortcut?(shortcut)
        // Don't stop recording - keep listening for more shortcuts
    }
    
    override func flagsChanged(with event: NSEvent) {
        // Don't capture modifier-only events
        super.flagsChanged(with: event)
    }
    
    func stopRecording() {
        isRecording = false
        stopGlobalEventMonitor()
        stopClickMonitor()
        
        // Resign first responder when stopping recording
        if window?.firstResponder == self {
            window?.makeFirstResponder(nil)
        }
    }
    
    func startGlobalEventMonitor() {
        // Stop any existing monitor first
        stopGlobalEventMonitor()
        
        // Monitor local key events to capture shortcuts even when focus is elsewhere in the window
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self = self, self.isRecording else { return event }
            
            if event.type == .keyDown {
                self.handleKeyboardEvent(event)
                return nil // Consume the event
            }
            
            return event
        }
    }
    
    private func stopGlobalEventMonitor() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    private func startClickMonitor() {
        stopClickMonitor()
        
        // Monitor clicks outside this view to lose focus
        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self = self, self.isRecording else { return event }
            
            // Check if click was outside this view
            let clickLocation = event.locationInWindow
            let viewFrame = self.convert(self.bounds, to: nil)
            
            if !viewFrame.contains(clickLocation) {
                // Click was outside - stop recording and lose focus
                DispatchQueue.main.async {
                    self.isRecording = false
                    self.onRecordingChanged?(false)
                }
            }
            
            return event
        }
    }
    
    private func stopClickMonitor() {
        if let monitor = clickMonitor {
            NSEvent.removeMonitor(monitor)
            clickMonitor = nil
        }
    }
    
    deinit {
        stopGlobalEventMonitor()
        stopClickMonitor()
    }
}