//
//  SupportTierRow.swift
//  HydroBar
//
//  Ligne d'un palier du pack Soutien (iPhone et Mac) : le nom du palier à
//  gauche, le prix à droite. Les trois paliers débloquent la même chose ;
//  le nom aide seulement à les distinguer.
//

import StoreKit
import SwiftUI

struct SupportTierRow: View {
    let product: Product

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: Self.name(for: product.id))
                .foregroundStyle(Color.primary)
            Spacer(minLength: 12)
            Text(verbatim: product.displayPrice)
                .monospacedDigit()
                .foregroundStyle(.tint)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    /// Nom localisé du palier, d'après l'ordre de `SupportPack.productIDs`.
    static func name(for productID: String) -> String {
        switch SupportPack.productIDs.firstIndex(of: productID) {
        case 0: String(localized: "Small", comment: "Support page: name of a support pack tier, shown left of its price")
        case 1: String(localized: "Medium", comment: "Support page: name of a support pack tier, shown left of its price")
        case 2: String(localized: "Large", comment: "Support page: name of a support pack tier, shown left of its price")
        default: ""
        }
    }
}
