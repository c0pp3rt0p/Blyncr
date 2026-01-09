//
//  AppDelegate.swift
//  BlyncLightMenuApp
//
//  Created by Craig Carrier on 1/6/25.
//

import Foundation
import SwiftUI



class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Configure app to be menu bar only (no dock icon)
        NSApp.setActivationPolicy(.accessory)
        
        // Basic device initialization for USB discovery
        var numberOfDevices: Int32 = 0
        let _ = BlyncWrapper.findDevices(&numberOfDevices)
    }
}
