//
//  HealthAlertView+Mac.swift
//  HydroBar
//
//  Une urgence reconnue dans un texte, sur le Mac. Il ne sait pas toujours
//  appeler : le numéro s'affiche et se copie, rien ne s'ouvre.
//

import SwiftUI

struct HealthAlertView: View {
    let alert: HealthAlert
    var number = HealthAlertText.number

    /// Rouge sombre, comme sur l'iPhone : le texte blanc y garde un contraste de 6 pour 1.
    private static let red = Color(red: 0.75, green: 0.09, blue: 0.14)
    /// Le bleu de l'action, assez sombre pour du texte blanc.
    private static let blue = Color(red: 0.0, green: 0.36, blue: 0.75)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Un malaise : le numéro d'abord. Des idées noires : les mots d'abord.
            if alert == .emergency { call }
            Text(verbatim: HealthAlertText.message(alert))
                .font(Theme.Font.bodyMedium)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if alert == .distress { call }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Le numéro en grand. Sans numéro connu, une phrase, sans couleur ni bouton.
    @ViewBuilder private var call: some View {
        if let number {
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    Text(verbatim: HealthAlertText.call(number: number))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                } icon: {
                    Image(systemName: "phone.fill").accessibilityHidden(true)
                }
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .accessibilityAddTraits(.isHeader)
                CopyNumberButton(number: number)
                    .font(Theme.Font.calloutEmphasis)
                    .buttonStyle(.plain)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.18), in: Capsule())
                    // Le bleu de la palette se perdrait sur le rouge et sur le bleu.
                    .popoverFocusRing(radius: 13, tone: 0xFFFFFF)
            }
            .foregroundStyle(Color.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                let shape = RoundedRectangle(cornerRadius: Theme.Radius.card)
                if alert == .emergency {
                    PieceFill(shape, Self.red, felt: FeltFill(.rounded(FeltPopover.plate), tone: 0xBF1724))
                } else {
                    PieceFill(shape, Self.blue, felt: FeltFill(.rounded(FeltPopover.plate), \.action))
                }
            }
        } else {
            Text(verbatim: HealthAlertText.call(number: nil))
                .font(.system(size: 16, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

/// Discrète, sous toute recherche : l'app ne reconnaît jamais toutes les urgences.
struct EmergencyLine: View {
    var number = HealthAlertText.number

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: "phone.fill").accessibilityHidden(true)
            Text(verbatim: HealthAlertText.line(number: number))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if let number {
                CopyNumberButton(number: number)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .font(Theme.Font.captionMedium)
        // Le gris secondaire du système n'y ferait que 3,4:1.
        .foregroundStyle(Color.primary.opacity(0.7))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CopyNumberButton: View {
    let number: String
    @State private var isCopied = false

    private var title: String { isCopied ? HealthAlertText.numberCopied : HealthAlertText.copyNumber }

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(number, forType: .string)
            isCopied = true
            AccessibilityNotification.Announcement(HealthAlertText.numberCopied).post()
        } label: {
            Label(title, systemImage: isCopied ? "checkmark" : "doc.on.doc")
                .contentShape(Rectangle())
        }
        .help(title)
    }
}
