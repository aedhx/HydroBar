//
//  AppDelegate+DuoBench.swift
//  HydroBar
//
//  Le banc « À deux » sur Mac : dans le popover, à la place de l'app.
//

#if DEBUG
import AppKit
import CloudKit
import SwiftUI

extension AppDelegate {
    @MainActor
    func showDuoBenchIfAsked() {
        guard DuoBench.isOpen else { return }
        let controller = NSHostingController(rootView: DuoBenchView(bench: .shared))
        controller.sizingOptions = .preferredContentSize
        popover?.contentViewController = controller
    }

    /// Un lien d'invitation touché. À froid, il arrive avant la barre de menu.
    @MainActor
    func application(_ application: NSApplication, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        guard DuoBench.isOpen else { return }
        DuoBench.shared.receive(metadata, cold: statusItem == nil)
        if let button = statusItem?.button, popover?.isShown == false { togglePopover(for: button) }
    }
}
#endif
