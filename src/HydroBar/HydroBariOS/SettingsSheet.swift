//
//  SettingsSheet.swift
//  HydroBariOS
//
//  Réglages en listes iOS (spec § 3). Programmes, Apple Santé et HydroBar+
//  arrivent aux phases 2 et 3.
//

import SwiftUI

/// Le thème réel du système. L'app force `.dark` à la racine (accueil en
/// vitre sombre) et ce choix se propage aux feuilles, y compris aux Réglages,
/// qui doivent suivre le système. L'écran n'est pas touché par ce forçage :
/// on lit son style, et la feuille le réapplique explicitement.
@MainActor
private final class SystemScheme: ObservableObject {
    @Published private(set) var scheme: ColorScheme = SystemScheme.current()

    private static func current() -> ColorScheme {
        let screen = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen }.first
        return screen?.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }

    func refresh() {
        let value = Self.current()
        if value != scheme { scheme = value }
    }
}

struct SettingsSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var system = SystemScheme()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink { HydrationSettingsForm(manager: manager) } label: {
                        Label { Text("Hydration", comment: "Settings tab") } icon: { Image(systemName: "drop.fill") }
                    }
                    NavigationLink { RemindersSettingsForm(manager: manager) } label: {
                        Label { Text("Reminders", comment: "Settings tab") } icon: { Image(systemName: "bell.fill") }
                    }
                    NavigationLink { DaysSettingsForm(manager: manager) } label: {
                        Label { Text("Days", comment: "Settings section: days off and time off") } icon: { Image(systemName: "calendar") }
                    }
                    NavigationLink { DataSettingsForm(manager: manager) } label: {
                        Label { Text("Data", comment: "Settings section title for data export and import") }
                            icon: { Image(systemName: "externaldrive.fill") }
                    }
                }
                Section {
                    LabeledContent {
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                    } label: {
                        Text("Version", comment: "Label for current app version")
                    }
                }
            }
            .navigationTitle(Text("Settings", comment: "Title for settings view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings", comment: "Title for settings view")
                        .font(BrandFonts.display(18, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
        }
        .tint(Brand.action)
        // Réapplique le thème du système (voir `SystemScheme`).
        .preferredColorScheme(system.scheme)
        .environment(\.colorScheme, system.scheme)
        .onAppear { system.refresh() }
        .onChange(of: scenePhase) { _, _ in system.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            system.refresh()
        }
    }
}

#Preview {
    SettingsSheet(manager: .shared)
}
