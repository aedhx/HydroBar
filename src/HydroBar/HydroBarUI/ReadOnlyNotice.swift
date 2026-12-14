//
//  ReadOnlyNotice.swift
//  HydroBar
//
//  Le journal vient d'une version plus récente (spec § 4) : rien ne
//  s'enregistre. On le dit au-dessus des touches plutôt que d'ignorer les
//  taps sans explication.
//

import SwiftUI

struct ReadOnlyNotice: View {
    var body: some View {
        Label {
            Text("This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.",
                 comment: "Notice when the intake log was written by a newer version")
        } icon: {
            Image(systemName: "arrow.down.app")
        }
        #if os(iOS)
        .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
        .foregroundStyle(Brand.labelOnDark)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.pillFill))
        #else
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        #endif
        .accessibilityElement(children: .combine)
    }
}
