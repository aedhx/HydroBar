//
//  PackLockBadge.swift
//  HydroBariOS
//
//  « Cadenas + Pack Soutien » (pas un Label : la liste ancrait le séparateur sur lui) : marque un élément cosmétique réservé au pack.
//

import SwiftUI

struct PackLockBadge: View {
    static var text: String {
        String(localized: "Support pack", comment: "Badge on a cosmetic item reserved to the support pack")
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill")
            Text("Support pack", comment: "Badge on a cosmetic item reserved to the support pack")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityLabel(Self.text)
    }
}
