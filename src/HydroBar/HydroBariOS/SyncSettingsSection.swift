//
//  SyncSettingsSection.swift
//  HydroBariOS
//
//  Réglages › Données › iCloud (spec § 7). Feuille au thème du système.
//

import SwiftUI

struct SyncSettingsSection: View {
    @ObservedObject var sync: SyncCoordinator

    private var controls: SyncControls {
        SyncControls(state: sync.state, isEnabled: sync.isEnabled, gateAllows: sync.gate.allowsSync)
    }

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { sync.isEnabled },
                                 set: { enabled in Task { await sync.setEnabled(enabled) } })) {
                Text("Sync with iCloud", comment: "Toggle: iCloud sync")
            }
            .disabled(!controls.toggleEnabled)
            TimelineView(.periodic(from: .now, by: 30)) { context in
                // « À jour » reste neutre : le vert est réservé à l'objectif atteint.
                Label {
                    Text(verbatim: SyncStatusText.text(for: sync.state, now: context.date))
                } icon: {
                    Image(systemName: SyncStatusText.symbol(for: sync.state))
                }
                .font(BrandFonts.text(15, relativeTo: .subheadline))
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
            }
            Button(String(localized: "Sync Now", comment: "Button: sync with iCloud right away")) {
                Task { await sync.syncNow() }
            }
            .disabled(!controls.syncNowEnabled)
        } header: {
            Text(verbatim: "iCloud")
        } footer: {
            Text("Your data goes through your private iCloud. HydroBar has no server.",
                 comment: "Explanation under the iCloud sync settings")
        }
    }
}
