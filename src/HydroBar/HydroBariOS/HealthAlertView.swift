//
//  HealthAlertView.swift
//  HydroBariOS
//
//  Une urgence reconnue dans un texte : le message et son bouton d'appel. Et
//  la ligne d'urgence, sous toute recherche dans « Comprendre ».
//

import SwiftUI

struct HealthAlertView: View {
    let alert: HealthAlert
    var number = HealthAlertText.number

    /// Rouge sombre : le texte blanc y garde un contraste de 6 pour 1.
    private static let red = Color(red: 0.75, green: 0.09, blue: 0.14)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Un malaise : le numéro d'abord. Des idées noires : les mots d'abord, sauf aux plus grandes
    /// tailles, où ils repousseraient le bouton sous le clavier.
    private var callsFirst: Bool { alert == .emergency || dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if alert.callsForHelp, callsFirst { call }
            Text(verbatim: HealthAlertText.message(alert))
                .font(BrandFonts.text(17, weight: .medium, relativeTo: .body))
                .foregroundStyle(Theme.label)
                .fixedSize(horizontal: false, vertical: true)
            if alert.callsForHelp, !callsFirst { call }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var call: some View {
        EmergencyLink(number: number) {
            EmergencyLabel(text: HealthAlertText.call(number: number))
                .font(BrandFonts.text(20, weight: .semibold, relativeTo: .title3))
                .foregroundStyle(number == nil ? AnyShapeStyle(Theme.label) : AnyShapeStyle(Brand.labelOnAction))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background { callBackground }
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var callBackground: some View {
        if number == nil {
            // Rien à toucher : pas l'air d'un bouton.
            shape.fill(Color.primary.opacity(0.08))
        } else if alert == .emergency {
            PieceFill(shape, Self.red, felt: FeltFill(.rounded(20), tone: 0xBF1724, lift: .button))
        } else {
            PieceFill(shape, Brand.action, felt: FeltFill(.rounded(20), \.action, lift: .button))
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 20, style: .continuous) }
}

/// Discrète, au-dessus du clavier : l'app ne reconnaît jamais toutes les urgences.
struct EmergencyLine: View {
    var number = HealthAlertText.number

    var body: some View {
        EmergencyLink(number: number) {
            EmergencyLabel(text: HealthAlertText.line(number: number))
                .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
                // Le gris secondaire du système n'y ferait que 3,4:1.
                .foregroundStyle(Color.primary.opacity(0.7))
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        // Plafonnée : avec le clavier, elle prendrait la place des fiches.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 14)
        .background(.bar)
    }
}

private struct EmergencyLabel: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "phone.fill").accessibilityHidden(true)
            Text(verbatim: text)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Ouvre le téléphone, qui demande confirmation : l'app n'appelle jamais
/// seule. Sans numéro connu, un simple texte.
private struct EmergencyLink<Label: View>: View {
    let number: String?
    @ViewBuilder let label: Label

    var body: some View {
        if let url = HealthAlertText.phoneURL(number: number) {
            Link(destination: url) { label }
        } else {
            label
        }
    }
}
