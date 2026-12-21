//
//  OnboardingAlsoStepMac.swift
//  HydroBar
//
//  Les trois cartes de la page « Et aussi » sur Mac (spec 2026-12-21 § 2.2,
//  écarts 2 et 5) : où trouver les défis, la saisie rapide, et l'iPhone avec
//  un code QR vers la fiche App Store, à droite de la carte. Rien à régler.
//

import SwiftUI

struct MacAlsoCards: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            card(symbol: "flag.checkered", title: AlsoPageText.challengesTitle,
                 message: AlsoPageText.joined([AlsoPageText.challengesBody, AlsoPageText.challengesMacHint]))
            card(symbol: "keyboard", title: AlsoPageText.everywhereTitle, message: AlsoPageText.everywhereMac)
            otherDeviceCard
            Text(verbatim: AlsoPageText.free)
                .font(Theme.Font.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var otherDeviceCard: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                cardText(symbol: "iphone", title: AlsoPageText.otherDeviceTitle,
                         message: AlsoPageText.otherDeviceBody(platform: .mac, note: AlsoPage.syncNote(for: sync.state)))
                Link(AlsoPageText.openInAppStore, destination: AppLinks.appStore)
                    .font(Theme.Font.bodyMedium)
            }
            Spacer(minLength: 0)
            VStack(spacing: 4) {
                QRCodeView(url: AppLinks.appStore)
                Text(verbatim: AlsoPageText.scanWithIPhone)
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(width: 100)
            }
            .accessibilityHidden(true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
    }

    private func card(symbol: String, title: String, message: String) -> some View {
        cardText(symbol: symbol, title: title, message: message)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
    }

    private func cardText(symbol: String, title: String, message: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(Theme.Font.bodyEmphasis)
                Text(verbatim: message)
                    .font(Theme.Font.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Theme.water)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .fill(Color.primary.opacity(0.05))
    }
}
