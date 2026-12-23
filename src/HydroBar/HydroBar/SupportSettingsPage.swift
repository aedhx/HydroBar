//
//  SupportSettingsPage.swift
//  HydroBar
//
//  Onglet « Support » : le pack cosmétique optionnel (spec § 6). Sur le Mac
//  App Store, les trois paliers d'achat intégré ; dans le DMG, tout est déjà
//  débloqué, avec les liens Sponsors et App Store. Aucun lien Sponsors ni
//  lien d'achat externe dans le build App Store (guideline 3.1.1).
//

import SwiftUI
import AppKit
#if APP_STORE
import StoreKit
#endif

struct SupportSettingsPage: View {
    #if APP_STORE
    @EnvironmentObject private var support: SupportStore
    #endif

    var body: some View {
        SettingsPage {
            SettingsCard {
                Text("""
                    HydroBar is free, with no ads or subscription. The support pack helps pay for the Apple membership \
                    and the tools, and unlocks colours and menu bar icons.
                    """,
                     comment: "Support page on the Mac: why the pack exists")
                    .fixedSize(horizontal: false, vertical: true)
            }
            #if APP_STORE
            if support.isUnlocked {
                thanksCard
            } else {
                purchaseCard
            }
            SettingsCard {
                Button(String(localized: "Restore purchases", comment: "Support page: restore previous purchases")) {
                    Task { await support.restore() }
                }
                // Verrouillé, l'échec s'affiche déjà sous les prix.
                if support.isUnlocked, case .failed(let message) = support.state {
                    Text(verbatim: message).font(.caption).foregroundStyle(.secondary)
                }
            }
            #else
            directCard
            #endif
        }
    }

    #if APP_STORE
    private var thanksCard: some View {
        SettingsCard {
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
        }
    }

    private var purchaseCard: some View {
        SettingsCard(footer: support.products.isEmpty ? nil
                     : Text("All three unlock the same things.", comment: "Support page: footer under the three price buttons")) {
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
                        ProgressView().controlSize(.small)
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
        }
        // Prix absents (lancement hors ligne) : nouvel essai à chaque ouverture.
        .task { await support.loadProductsIfNeeded() }
    }
    #else
    private var directCard: some View {
        SettingsCard {
            Button {
                open("https://github.com/sponsors/aedhx")
            } label: {
                Text("Support on GitHub Sponsors", comment: "Support page, DMG build: opens GitHub Sponsors")
                    .frame(maxWidth: .infinity)
            }
            Button {
                NSWorkspace.shared.open(AppLinks.appStore)
            } label: {
                Text("Buy on the Mac App Store", comment: "Support page, DMG build: opens the Mac App Store listing")
                    .frame(maxWidth: .infinity)
            }
            Text("Everything is already unlocked in this version.", comment: "Support page, DMG build: no purchase needed")
                .foregroundStyle(.secondary)
        }
    }

    private func open(_ string: String) {
        if let url = URL(string: string) { NSWorkspace.shared.open(url) }
    }
    #endif
}
