//
//  AppearanceSettingsCard.swift
//  HydroBar
//
//  Carte « Apparence » de la page Général : le thème du popover (spec
//  2026-12-24 § 6), puis, sous le Verre, le style des cartes (spec 2026-12-17 § 5).
//

import SwiftUI

struct AppearanceSettingsCard: View {
    @AppStorage(AppTheme.storageKey) private var storedTheme = AppTheme.glass.rawValue
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// Le thème du réglage : cette fenêtre, elle, reste toujours en Verre.
    private var isFelt: Bool { CardStyleRoot.theme(stored: storedTheme) == .felt }

    var body: some View {
        SettingsCard(title: Text("Appearance", comment: "Settings section: look of the app"), footer: Text(verbatim: footer)) {
            LabeledContent {
                ThemeChoiceMac()
            } label: {
                Text(verbatim: ThemeText.title)
            }
            if !isFelt { cardStylePicker }
        }
        .onChange(of: isFelt) { if !isFelt { FeltPopoverKeeper.shared.release() } }
        // Une autre page, ou la fenêtre fermée : elle garde sa page, qui ne disparaît alors pas d'elle-même.
        .onDisappear { FeltPopoverKeeper.shared.previewClosed(isFelt: isFelt) }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
            guard (note.object as? NSWindow)?.contentViewController is SettingsTabViewController else { return }
            FeltPopoverKeeper.shared.previewClosed(isFelt: isFelt)
        }
    }

    private var footer: String {
        Self.footer(isFelt: isFelt, reduceTransparency: reduceTransparency)
    }

    /// Le style Plein imposé ne concerne que le Verre.
    static func footer(isFelt: Bool, reduceTransparency: Bool) -> String {
        !isFelt && reduceTransparency ? ThemeText.footer + "\n" + CardStyleText.reducedTransparencyFooter : ThemeText.footer
    }

    private var cardStylePicker: some View {
        Picker(selection: Binding(
            get: { CardStyle.selectable(stored: stored, supportsLiquidGlass: LiquidGlass.isSupported).rawValue },
            set: { stored = $0 }
        )) {
            ForEach(CardStyle.available(supportsLiquidGlass: LiquidGlass.isSupported), id: \.self) { style in
                Text(verbatim: CardStyleText.name(style)).tag(style.rawValue)
            }
        } label: {
            Text("Card Style", comment: "Appearance settings section: how cards look")
        }
        .pickerStyle(.radioGroup)
    }
}
