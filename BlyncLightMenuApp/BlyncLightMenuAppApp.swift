//
//  BlyncLightMenuAppApp.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/3/25.
//

import SwiftUI
import Carbon



// MARK: - Device Models
/// Represents a discovered Embrava Blync USB LED device
/// 
/// This model encapsulates the essential information needed to identify and control
/// a physical Blync device connected via USB. Each device has a unique combination
/// of type identifier and serial number for reliable tracking across disconnect/reconnect cycles.
/// 
/// **Properties:**
/// - `index`: Runtime device index assigned by the SDK (may change on reconnect)
/// - `type`: Hardware model identifier used for device-specific capabilities
/// - `uniqueId`: Hardware serial number for persistent device identification
/// - `displayName`: Human-readable device model name for UI display
/// 
/// **Supported Models:**
/// Supports all Embrava Blync device models including V30, V40, Lumena series,
/// Wireless variants, and legacy TenX models. See `getDeviceTypeName` for complete list.
struct BlyncDevice {
    let index: UInt8
    let type: UInt8
    let uniqueId: UInt32
    let uniqueIdString: String
    let displayName: String
    
    init(index: UInt8, type: UInt8, uniqueId: UInt32) {
        self.index = index
        self.type = type
        self.uniqueId = uniqueId
        self.uniqueIdString = String(uniqueId)
        self.displayName = BlyncDevice.getDeviceTypeName(type)
    }
    
    /// Maps device type constants to user-friendly names
    static func getDeviceTypeName(_ deviceType: UInt8) -> String {
        switch deviceType {
        case 1: return "Blync TenX V1.0"
        case 2: return "Blync TenX V2.0"
        case 3: return "Blync V30"
        case 4: return "Blync V30S"
        case 5: return "Blync Lumena 110"
        case 6: return "Blync Wireless V30S"
        case 7: return "Blync Mini V30S"
        case 8: return "Blync Lumena 120"
        case 9: return "Blync Lumena"
        case 10: return "Blync Lumena 210"
        case 11: return "Blync Lumena 220"
        case 12: return "Blync Embedded V30"
        case 13: return "Blync Mini V40S"
        case 14: return "Blync Wireless V40S"
        case 15: return "Blync V40"
        case 16: return "Blync V40S"
        case 17: return "Blync NameDisplay"
        case 21: return "Plantronics Status"
        case 22: return "Blync Mini V40S v2.0"
        case 23: return "Blync V40 v2.0"
        case 24: return "Blync V40S v2.0"
        default: return "Unknown Device (Type \(deviceType))"
        }
    }
}

// MARK: - StatusViewModel
/// Core view model responsible for LED status management and hardware communication
/// 
/// This ObservableObject serves as the central coordinator for the Blync LED control system, managing:
/// - **LED Status State**: Current active status with automatic UI updates via @Published properties
/// - **Hardware Communication**: Direct integration with Embrava Blync USB devices through BlyncWrapper
/// - **Global Hotkeys**: System-wide keyboard shortcuts using Carbon Event Manager for instant status changes
/// - **Device Management**: USB device discovery, hot plug/unplug handling, and device selection
/// - **Screen Lock Integration**: Automatic status changes based on macOS screen lock/unlock events
/// - **Data Persistence**: Saves current status between app launches via AppStorage
/// 
/// **Architecture Notes:**
/// - Uses weak references in closures to prevent retain cycles
/// - Integrates with LEDStatusManager for user-configurable status definitions
/// - Employs Carbon API for reliable global hotkey registration
/// - Thread-safe operations with proper main queue dispatching for UI updates
final class StatusViewModel: ObservableObject {
    /// Current LED status with automatic persistence
    @Published var currentStatus: LEDStatus? {
        didSet {
            // Update the current color for UI display
            currentColor = currentStatus?.displayColor ?? Color.black
            // Save to persistent storage
            if let status = currentStatus {
                savedStatusID = status.id.uuidString
            }
            // Update physical LED hardware
            setLEDColor()
        }
    }
    
    /// Current color displayed on menu bar icon (derived from currentStatus)
    @Published var currentColor: Color = Color.black
    
    /// Available Blync devices discovered at startup
    @Published var availableDevices: [BlyncDevice] = []
    
    /// Currently selected device for LED control (default to first device)
    @Published var selectedDeviceIndex: UInt8 = 0
    
    /// LED status manager for configurable states
    @ObservedObject var statusManager: LEDStatusManager
    
    /// Persistent storage for status ID between app launches
    @AppStorage("ledStatusID") private var savedStatusID: String = ""
    
    /// Registered hotkey references for cleanup
    private var registeredHotkeys: [EventHotKeyRef] = []
    
    
    init(statusManager: LEDStatusManager) {
        self.statusManager = statusManager
        
        // Restore saved status from previous session
        restoreSavedStatus()
        
        // Discover available Blync devices at startup
        discoverDevices()
        
        // Register for device hot plug/unplug events
        setupDeviceHotPlugCallbacks()
        
        // Register for macOS screen lock/unlock notifications to auto-change LED status
        let dnc = DistributedNotificationCenter.default()
        
        // When screen locks, set to "Busy" status
        let _ = dnc.addObserver(forName: .init("com.apple.screenIsLocked"),
                                       object: nil, queue: .main) { _ in
            self.setStatusByName("Busy")
        }
        
        // When screen unlocks, set to "Available" status
        let _ = dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"),
                                         object: nil, queue: .main) { _ in
            self.setStatusByName("Available")
        }
        
        // Register global hotkeys for configured shortcuts
        registerGlobalHotkeys()
        
        // Listen for shortcut changes
        NotificationCenter.default.addObserver(forName: .ledShortcutsChanged, 
                                             object: nil, 
                                             queue: .main) { _ in
            self.updateHotkeyRegistration()
        }
    }
    
    // MARK: - Status Management
    
    /// Sets the LED status and updates hardware
    /// - Parameter status: The LED status to set
    func setStatus(_ status: LEDStatus) {
        currentStatus = status
        setLEDColor()
    }
    
    /// Sets LED status by name (used for screen lock/unlock automation)
    /// - Parameter name: Name of the status to set
    func setStatusByName(_ name: String) {
        if let status = statusManager.enabledStates.first(where: { $0.name == name }) {
            setStatus(status)
        }
    }
    
    /// Restores the saved status from persistent storage
    private func restoreSavedStatus() {
        if let savedUUID = UUID(uuidString: savedStatusID),
           let savedStatus = statusManager.findStatus(by: savedUUID) {
            currentStatus = savedStatus
            currentColor = savedStatus.displayColor
        } else {
            // Default to "Off" status if saved state is invalid
            if let offStatus = statusManager.enabledStates.first(where: { $0.name == "Off" }) {
                currentStatus = offStatus
                currentColor = offStatus.displayColor
            }
        }
    }
    
    
    /// Sends current status color to physical LED via Embrava SDK
    private func setLEDColor() {
        guard let status = currentStatus else { return }
        
        let rgbBytes = status.colorComponents.toRGBBytes()
        // Send to currently selected device
        BlyncWrapper.turnonrgblights(selectedDeviceIndex, 
                                   byRedLevel: rgbBytes.red, 
                                   byGreenLevel: rgbBytes.green, 
                                   byBlueLevel: rgbBytes.blue)
    }
    
    
    // MARK: - Device Hot Plug Management
    
    /// Sets up callbacks for USB device hot plug/unplug events
    /// Runs device discovery immediately on callback to avoid menu tracking delays
    private func setupDeviceHotPlugCallbacks() {
        BlyncWrapper.registerHotPlugCallback { [weak self] in
            DispatchQueue.global(qos: .userInitiated).async {
                Thread.sleep(forTimeInterval: 0.3)
                self?.discoverDevices()
            }
        }

        BlyncWrapper.registerHotUnplugCallback { [weak self] in
            DispatchQueue.global(qos: .userInitiated).async {
                Thread.sleep(forTimeInterval: 0.3)
                self?.handleDeviceUnplugged()
            }
        }
    }
    
    /// Handles device unplugging by refreshing list and validating current selection
    private func handleDeviceUnplugged() {
        let previousSelectedIndex = selectedDeviceIndex

        discoverDevices()

        // Check if selected device is still available
        if previousSelectedIndex >= availableDevices.count {
            if !availableDevices.isEmpty {
                selectedDeviceIndex = 0
                setLEDColor()
            }
        }
    }
    
    // MARK: - Device Management
    
    /// Discovers available Blync devices and populates the device list
    /// This method queries the Embrava SDK for connected USB devices and creates BlyncDevice objects
    /// for each discovered device, including their unique identifiers for tracking across hot plug events
    func discoverDevices() {
        var deviceCount: Int32 = 0
        BlyncWrapper.findDevices(&deviceCount)

        var discoveredDevices: [BlyncDevice] = []

        for i in 0..<deviceCount {
            let deviceIndex = UInt8(i)
            let deviceType = BlyncWrapper.getDeviceType(deviceIndex)

            var uniqueId: UInt32 = 0
            let idResult = BlyncWrapper.getDeviceUniqueId(deviceIndex, uniqueId: &uniqueId)

            let device = BlyncDevice(
                index: deviceIndex,
                type: deviceType,
                uniqueId: idResult == 0 ? uniqueId : 0
            )
            discoveredDevices.append(device)
        }

        DispatchQueue.main.async {
            self.objectWillChange.send()
            self.availableDevices = discoveredDevices

            if !discoveredDevices.isEmpty && self.selectedDeviceIndex >= discoveredDevices.count {
                self.selectedDeviceIndex = 0
            }

            if !discoveredDevices.isEmpty {
                self.setLEDColor()
            }

            self.objectWillChange.send()
        }
    }
    
    /// Selects a device for LED control and updates the physical LED to match current status
    /// - Parameter deviceIndex: Zero-based index of the device to select from availableDevices array
    func selectDevice(_ deviceIndex: UInt8) {
        guard deviceIndex < availableDevices.count else { return }
        
        selectedDeviceIndex = deviceIndex
        
        // Apply current status to newly selected device
        setLEDColor()
    }
    
    // MARK: - Global Hotkey Management
    
    /// Registers global hotkeys for all enabled statuses that have keyboard shortcuts configured
    /// This system allows users to change LED status from anywhere in the OS using their configured shortcuts
    /// Only enabled statuses with non-nil keyboard shortcuts are registered to avoid conflicts
    private func registerGlobalHotkeys() {
        // Clean up any existing registrations first
        unregisterAllHotkeys()
        
        // Install Carbon event handler to process hotkey events
        installHotkeyEventHandler()
        
        // Register each configured shortcut with the system
        for status in statusManager.enabledStates {
            guard let shortcut = status.keyboardShortcut else { continue }
            registerHotkey(for: status, shortcut: shortcut)
        }
    }
    
    /// Installs a Carbon event handler to process global hotkey press events
    /// Uses the legacy Carbon Event Manager API as it's the most reliable way to register
    /// system-wide keyboard shortcuts that work regardless of which app has focus
    private func installHotkeyEventHandler() {
        let eventTypes = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard), 
                                       eventKind: OSType(kEventHotKeyPressed))]
        
        InstallEventHandler(GetApplicationEventTarget(), 
                           { (nextHandler, event, userData) -> OSStatus in
            guard let userData = userData, let event = event else { return OSStatus(eventNotHandledErr) }
            let viewModel = Unmanaged<StatusViewModel>.fromOpaque(userData).takeUnretainedValue()
            return viewModel.handleHotkeyEvent(event)
        }, 1, eventTypes, 
           Unmanaged.passUnretained(self).toOpaque(), nil)
    }
    
    /// Handles global hotkey press events received from the Carbon Event Manager
    /// Matches the pressed hotkey against registered shortcuts and updates LED status accordingly
    /// - Parameter event: Carbon event containing the hotkey information
    /// - Returns: OSStatus indicating whether the event was handled successfully
    private func handleHotkeyEvent(_ event: EventRef) -> OSStatus {
        var hotkeyID = EventHotKeyID()
        let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                     EventParamType(typeEventHotKeyID), nil,
                                     MemoryLayout<EventHotKeyID>.size, nil, &hotkeyID)
        
        guard result == noErr else { return result }
        
        // Search for matching shortcut and trigger status change
        for status in statusManager.enabledStates {
            guard let shortcut = status.keyboardShortcut else { continue }
            if UInt32(shortcut.hotkeyID) == hotkeyID.id {
                DispatchQueue.main.async {
                    self.setStatus(status)
                }
                return noErr
            }
        }
        
        return OSStatus(eventNotHandledErr)
    }
    
    /// Registers a global hotkey for a specific LED status using the Carbon Event Manager
    /// - Parameters:
    ///   - status: The LED status this hotkey should trigger
    ///   - shortcut: The keyboard shortcut configuration containing key code and modifiers
    private func registerHotkey(for status: LEDStatus, shortcut: KeyboardShortcut) {
        var hotKeyRef: EventHotKeyRef?
        let hotkeyID = EventHotKeyID(
            signature: OSType(bitPattern: 0x424C4E43), // 'BLNC' - unique signature for this app
            id: UInt32(shortcut.hotkeyID)
        )
        
        let result = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            shortcut.modifierFlags,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        
        // Store successful registrations for later cleanup
        if result == noErr, let hotKeyRef = hotKeyRef {
            registeredHotkeys.append(hotKeyRef)
        }
    }
    
    /// Unregisters all currently registered hotkeys from the system
    /// Called during cleanup and before re-registering shortcuts to avoid conflicts
    private func unregisterAllHotkeys() {
        for hotKeyRef in registeredHotkeys {
            UnregisterEventHotKey(hotKeyRef)
        }
        registeredHotkeys.removeAll()
    }
    
    /// Updates hotkey registration when shortcuts change in settings
    /// This method is called via NotificationCenter when LEDStatusManager saves changes
    func updateHotkeyRegistration() {
        registerGlobalHotkeys()
    }
}


// MARK: - BlyncLightMenuAppApp
/// Main SwiftUI application for controlling Embrava Blync USB LED lights
/// 
/// This menu bar application provides an intuitive interface for managing LED status indicators
/// that help communicate user availability in remote work environments. The app runs exclusively
/// in the menu bar without a dock presence for minimal system footprint.
/// 
/// **Key Features:**
/// - **Menu Bar Interface**: Clean picker-based status selection with colored indicators
/// - **Global Hotkeys**: System-wide keyboard shortcuts for instant status changes
/// - **Multi-Device Support**: Automatic discovery and management of multiple Blync devices
/// - **Screen Lock Integration**: Automatic status changes based on system lock state
/// - **Persistent Settings**: User preferences and status configurations saved between launches
/// 
/// **Architecture:**
/// - Uses MenuBarExtra for native macOS menu bar integration
/// - Employs MVVM pattern with StatusViewModel as central coordinator
/// - Integrates C++ Embrava SDK through Objective-C++ wrapper (BlyncWrapper)
/// - Leverages SwiftUI for modern, declarative user interface
/// 
/// **System Requirements:**
/// - macOS 13.0+ (required for MenuBarExtra)
/// - USB access entitlements for hardware communication
/// - Accessibility permissions for global hotkey functionality
@main
struct BlyncLightMenuAppApp: App {
    /// Integrates AppDelegate for USB device initialization and lifecycle management
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    /// LED status manager for configurable states
    @ObservedObject var statusManager: LEDStatusManager
    
    /// Device nickname manager for friendly names
    @ObservedObject var deviceNicknameManager: DeviceNicknameManager
    
    /// Core state management for LED colors and hardware communication  
    @ObservedObject var viewModel: StatusViewModel
    
    /// Status bar controller - must be retained to keep menu bar icon visible
    @State private var statusBarController: StatusBarController?
    
    init() {
        let manager = LEDStatusManager()
        let nicknameManager = DeviceNicknameManager()
        let vm = StatusViewModel(statusManager: manager)
        
        self._statusManager = ObservedObject(wrappedValue: manager)
        self._deviceNicknameManager = ObservedObject(wrappedValue: nicknameManager)
        self._viewModel = ObservedObject(wrappedValue: vm)
    }
    
    var body: some Scene {
        // MARK: - Hidden Main Window
        /// Hidden window that keeps the app running while StatusBarController manages menu bar
        Window("BlyncApp", id: "main") {
            EmptyView()
                .frame(width: 1, height: 1)
                .onAppear {
                    // Initialize status bar controller and keep it retained
                    if statusBarController == nil {
                        statusBarController = StatusBarController(statusManager: statusManager, deviceNicknameManager: deviceNicknameManager, viewModel: viewModel)
                    }
                    
                    // Hide the main window immediately
                    DispatchQueue.main.async {
                        if let window = NSApplication.shared.windows.first(where: { $0.identifier?.rawValue == "main" }) {
                            window.orderOut(nil)
                        }
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.topLeading)
        
        // MARK: - Settings Window
        /// Modal settings window for configuring LED statuses
        Window("Settings", id: "settings") {
            SettingsWindow(statusManager: statusManager, deviceNicknameManager: deviceNicknameManager, viewModel: viewModel)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
    
}
