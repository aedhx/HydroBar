//
//  SettingsForm.swift
//  HydroBarUI
//
//  Un formulaire des Réglages (spec 2026-12-24 § 2). Il reste celui du système ;
//  sous la Feutrine, l'iPhone lui donne un fond sable et des lignes papier, sans
//  matière ni couture ; les gris du système y sont relevés (`GlassSheetTrait`).
//  Le même arbre de vues dans les deux thèmes : en changer dans Réglages ›
//  Apparence garde la page, sa place et ce qu'on y tapait.
//

import SwiftUI

#if os(iOS)
private struct HasFeltSettingsKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Les couleurs des Réglages sous la Feutrine. `isFelt` y reste faux : ni touche, ni carte n'y change.
    var hasFeltSettings: Bool {
        get { self[HasFeltSettingsKey.self] }
        set { self[HasFeltSettingsKey.self] = newValue }
    }
}

struct SettingsForm<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.hasFeltSettings) private var hasFeltSettings
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = FeltPalette.of(scheme)
        Form {
            Group { content }
                .listRowBackground(hasFeltSettings ? Color(palette.settingsRow) : nil)
        }
        // Hors des Réglages (le choix d'un défi ouvert depuis Aujourd'hui), `feltForm` laisse voir le ciel :
        // `.automatic`, posé plus près du formulaire, l'emporterait sur lui.
        .scrollContentBackground(hasFeltSettings || isFelt ? .hidden : .automatic)
        .background { if hasFeltSettings { Color(palette.settingsGround).ignoresSafeArea() } }
    }
}
#else
struct SettingsForm<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View { Form { content } }
}
#endif

extension View {
    /// Une note dans une ligne des Réglages. `.secondary` y vaut la moitié de l'encre, 3,9:1 sur le papier de la
    /// Feutrine, et le contraste relevé n'y change rien : elle y prend le gris des pieds de section.
    func settingsNote() -> some View { foregroundStyle(SettingsNoteStyle()) }
}

extension Text {
    /// Posé sur le texte lui-même : à travers un modificateur, le gris du système se mêle au fond et change.
    func settingsNote() -> Text { foregroundStyle(SettingsNoteStyle()) }

    /// L'explication sous le titre d'un interrupteur : le système lui donne déjà son gris, gardé sous le Verre.
    func toggleNote() -> Text { foregroundStyle(SettingsNoteStyle(isToggle: true)) }
}

private struct SettingsNoteStyle: ShapeStyle {
    var isToggle = false

    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        #if os(iOS)
        if environment.hasFeltSettings { return AnyShapeStyle(Color(uiColor: .secondaryLabel)) }
        #endif
        return isToggle ? AnyShapeStyle(.foreground) : AnyShapeStyle(.secondary)
    }
}

/// L'orange d'un avertissement ; celui du système ne ferait que 4,1:1 sur le papier des Réglages, il s'y assombrit.
struct SettingsWarningStyle: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        #if os(iOS)
        if environment.hasFeltSettings { return Color(FeltPalette.of(environment.colorScheme).warning) }
        #endif
        return Theme.warning
    }
}
