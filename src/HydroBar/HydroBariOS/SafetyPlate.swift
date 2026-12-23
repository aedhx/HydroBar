//
//  SafetyPlate.swift
//  HydroBariOS
//
//  La note de sécurité (spec § 6) : calme, sans alarme, à fermer pour la
//  journée. Vitre `plate`, comme la plaque de notification.
//

import SwiftUI

struct SafetyPlate: View {
    let note: SafetyNote
    let onClose: () -> Void
    /// Demi-hauteur des capitales du titre (15 points) : l'icône et ✕ se
    /// centrent sur sa première ligne à toutes les tailles de texte.
    @ScaledMetric(relativeTo: .subheadline) private var titleHalfCap: CGFloat = 5.25

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Brand.waterLight)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + titleHalfCap }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: note.title)
                    .font(BrandFonts.text(15, weight: .bold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                Text(verbatim: note.message)
                    .font(BrandFonts.text(14, relativeTo: .footnote))
                    .foregroundStyle(Brand.labelOnDark2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 12)
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(width: 44, height: 44)
            }
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + titleHalfCap }
            .accessibilityLabel(Text("Close", comment: "Close button for a celebration or a note"))
        }
        .padding(.leading, 14)
        .cardSurface(.plate, tint: .raised)
        .accessibilityElement(children: .contain)
    }
}
