//
//  HealthSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Santé (spec Santé § 3.1, 3.3) : écrire l'eau dans Santé
//  (éteint par défaut), et retirer d'un coup tout ce qu'HydroBar y a écrit.
//

import SwiftUI

struct HealthSettingsForm: View {
    @AppStorage(DeviceOnlyKeys.healthWriteEnabled) private var isEnabled = false
    @State private var isWorking = false
    @State private var denied = false
    @State private var confirmsRemoval = false
    @State private var removalFailed = false

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Binding(get: { isEnabled }, set: setEnabled)) {
                    Text("Write water to Health", comment: "Toggle: write each drink to Apple Health")
                    // swiftlint:disable:next line_length
                    Text("Each drink becomes a Water entry in Health, with the part that counts toward your goal. Drinks logged before you turn this on are not added.",
                         comment: "Explanation of writing water to Apple Health")
                        .toggleNote()
                }
                .disabled(!HealthAccess.isAvailable || isWorking)
                if denied {
                    Button {
                        HealthAccess.openHealthApp()
                    } label: {
                        Text("HydroBar can't write to Health. Allow it in the Health app: your profile picture › Apps › HydroBar.",
                             comment: "Shown when Health write access is denied")
                            .foregroundStyle(SettingsWarningStyle())
                    }
                }
            } footer: {
                if HealthAccess.isAvailable {
                    // swiftlint:disable:next line_length
                    Text("HydroBar never reads water logged by other apps. Nothing it reads from Health goes to iCloud: only the goal bonus you accept syncs, like your goal.",
                         comment: "Health settings footer")
                } else {
                    Text("Health isn't available in this version of HydroBar.",
                         comment: "Health settings footer in builds without HealthKit")
                }
            }

            Section {
                Button(role: .destructive) {
                    confirmsRemoval = true
                } label: {
                    Text("Remove HydroBar Data from Health", comment: "Button: delete all water HydroBar wrote to Health")
                }
                .disabled(!HealthAccess.isAvailable || isWorking)
                if removalFailed {
                    Text("The data couldn't be removed. Try again later.", comment: "Shown when removing Health data failed")
                        .foregroundStyle(SettingsWarningStyle())
                }
            }
        }
        .confirmationDialog(Text("Remove all the water HydroBar wrote to Health?",
                                 comment: "Confirmation title before deleting HydroBar data from Health"),
                            isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button(String(localized: "Remove", comment: "Button: remove data or today's goal bonus"), role: .destructive) {
                Task { await remove() }
            }
        } message: {
            Text("Your HydroBar log stays as it is. Writing to Health turns off.",
                 comment: "Confirmation message before deleting HydroBar data from Health")
        }
        .navigationTitle(Text("Health", comment: "Settings section: Apple Health"))
    }

    private func setEnabled(_ newValue: Bool) {
        denied = false
        guard newValue else {
            HealthWriter.shared.disable()
            return
        }
        isWorking = true
        Task {
            denied = !(await HealthWriter.shared.enable())
            isWorking = false
        }
    }

    private func remove() async {
        isWorking = true
        removalFailed = !(await HealthWriter.shared.removeAllFromHealth())
        isWorking = false
    }
}

#Preview {
    NavigationStack { HealthSettingsForm() }
}
