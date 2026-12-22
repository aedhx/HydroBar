//
//  SupportSettingsForm.swift
//  HydroBariOS
//
//  « Soutenir HydroBar » : les trois paliers du pack (spec § 6). Aucun lien
//  Sponsors sur iOS (guideline 3.1.1).
//

import SwiftUI

struct SupportSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @EnvironmentObject private var support: SupportStore

    var body: some View {
        Form {
            Section {
                Text("""
                    HydroBar is free, with no ads or subscription. The support pack helps pay for the Apple membership \
                    and the tools, and unlocks colours, wallpapers and icons.
                    """,
                     comment: "Support page: why the pack exists")
            }
            if support.isUnlocked {
                thanksSection
            } else {
                purchaseSection
            }
            Section {
                Button(String(localized: "Restore purchases", comment: "Support page: restore previous purchases")) {
                    Task { await support.restore() }
                }
            } footer: {
                // Verrouillé, l'échec s'affiche déjà sous les prix.
                if support.isUnlocked, case .failed(let message) = support.state {
                    Text(verbatim: message)
                }
            }
        }
        .navigationTitle(Text("Support HydroBar", comment: "Settings section: the optional support pack"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var thanksSection: some View {
        Section {
            Label {
                if support.isLegacyBuyer && !support.hasPurchase {
                    Text("Thank you for buying HydroBar: the support pack is yours.",
                         comment: "Support page: shown to people who bought the app when it was paid")
                } else {
                    Text("Thank you for your support!", comment: "Support page: shown once the pack is unlocked")
                }
            } icon: {
                Image(systemName: "heart.fill").foregroundStyle(.pink)
            }
            NavigationLink {
                AppearanceSettingsForm(manager: manager)
            } label: {
                Text("Choose colours and icons", comment: "Support page: opens the Appearance settings")
            }
        }
    }

    private var purchaseSection: some View {
        Section {
            ForEach(support.products, id: \.id) { product in
                Button {
                    Task { await support.purchase(product) }
                } label: {
                    SupportTierRow(product: product)
                }
                .disabled(support.state == .purchasing)
            }
            if support.products.isEmpty {
                if support.productsLoaded {
                    Text("Prices are unavailable right now.", comment: "Support page: the App Store returned no products")
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Loading prices…", comment: "Support page: prices are being fetched")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            switch support.state {
            case .pending:
                Text("Waiting for approval.", comment: "Support page: purchase awaiting Ask to Buy approval")
                    .font(.caption).foregroundStyle(.secondary)
            case .failed(let message):
                Text(verbatim: message).font(.caption).foregroundStyle(.secondary)
            case .idle, .purchasing:
                EmptyView()
            }
        } footer: {
            if !support.products.isEmpty {
                Text("All three unlock the same things.", comment: "Support page: footer under the three price buttons")
            }
        }
        // Prix absents (lancement hors ligne) : nouvel essai à chaque ouverture.
        .task { await support.loadProductsIfNeeded() }
    }
}
