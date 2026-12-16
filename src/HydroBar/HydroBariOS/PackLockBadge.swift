//
//  PackLockBadge.swift
//  HydroBariOS
//
//  « Cadenas + Pack Soutien » : marque un élément cosmétique réservé au pack.
//

import SwiftUI

struct PackLockBadge: View {
    static var text: String {
        String(localized: "Support pack", comment: "Badge on a cosmetic item reserved to the support pack")
    }

    var body: some View {
        Label {
            Text("Support pack", comment: "Badge on a cosmetic item reserved to the support pack")
        } icon: {
            Image(systemName: "lock.fill")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityLabel(Self.text)
    }
}
