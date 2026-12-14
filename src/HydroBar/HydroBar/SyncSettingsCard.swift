//
//  SyncSettingsCard.swift
//  HydroBar
//
//  Réglages › Général › iCloud sur Mac (spec § 7), en composants natifs.
//

import SwiftUI

struct SyncSettingsCard: View {
    @ObservedObject var sync: SyncCoordinator

    private var controls: SyncControls {
        SyncControls(state: sync.state, isEnabled: sync.isEnabled, gateAllows: sync.gate.allowsSync)
    }

    var body: some View {
        SettingsCard(title: Text(verbatim: "iCloud"),
                     footer: Text("Your data goes through your private iCloud. HydroBar has no server.",
                                  comment: "Explanation under the iCloud sync settings")) {
            Toggle(isOn: Binding(get: { sync.isEnabled },
                                 set: { enabled in Task { await sync.setEnabled(enabled) } })) {
                Text("Sync with iCloud", comment: "Toggle: iCloud sync")
            }
            .toggleStyle(.switch)
            .disabled(!controls.toggleEnabled)
            LabeledContent {
                Button(String(localized: "Sync Now", comment: "Button: sync with iCloud right away")) {
                    Task { await sync.syncNow() }
                }
                .controlSize(.small)
                .disabled(!controls.syncNowEnabled)
            } label: {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    Text(verbatim: SyncStatusText.text(for: sync.state, now: context.date))
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
