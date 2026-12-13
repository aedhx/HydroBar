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

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Brand.waterLight)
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
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("Close", comment: "Close button for a celebration or a note"))
        }
        .padding(.leading, 14)
        .padding(.vertical, 4)
        .glassPane(.plate, cornerRadius: 18)
        .accessibilityElement(children: .contain)
    }
}
