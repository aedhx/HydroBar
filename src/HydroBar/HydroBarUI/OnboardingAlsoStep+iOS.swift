//
//  OnboardingAlsoStep+iOS.swift
//  HydroBar
//
//  La page « Et aussi » de l'accueil iPhone (spec 2026-12-21 § 2) : trois
//  cartes à lire, rien à régler, sur `Brand.inset` comme les autres cartes
//  de l'accueil. « Voir les défis » termine l'accueil comme « Terminé »,
//  puis l'hôte ouvre le choix des défis.
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    var iosAlsoStep: some View {
        stepLayout(title: AlsoPageText.title, subtitle: AlsoPageText.subtitle) {
            AlsoCard(symbol: "flag.checkered", title: AlsoPageText.challengesTitle,
                     message: AlsoPageText.challengesBody) {
                if onShowChallenges != nil {
                    Button { finish(showingChallenges: true) } label: {
                        AlsoCardButtonLabel(title: AlsoPageText.seeChallenges, systemImage: "arrow.right")
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            AlsoCard(symbol: "square.grid.2x2", title: AlsoPageText.everywhereTitle,
                     message: AlsoPageText.everywherePhone) { EmptyView() }
            PhoneOtherDeviceCard(sync: AppSync.coordinator)
            Text(verbatim: AlsoPageText.free)
                .font(BrandFonts.text(15, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }
}

/// Une carte de la page : symbole, titre, une ou deux phrases, et un bouton s'il y a lieu.
struct AlsoCard<Footer: View>: View {
    let symbol: String
    let title: String
    let message: String
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Brand.waterLight)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Brand.pillFill))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: title)
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: message)
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            footer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
    }
}

/// Le bouton secondaire d'une carte, habillé comme « Retour » du pied de page.
struct AlsoCardButtonLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Label(title, systemImage: systemImage)
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .callout))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(shape.fill(Brand.glassControl))
            .overlay(shape.strokeBorder(Brand.glassControlRim, lineWidth: 1))
            .contentShape(shape)
    }
}

/// « L'autre appareil » : suit l'état de la synchro (sans compte iCloud,
/// synchro coupée) et partage le lien de la fiche App Store.
struct PhoneOtherDeviceCard: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        AlsoCard(symbol: "laptopcomputer", title: AlsoPageText.otherDeviceTitle,
                 message: AlsoPageText.otherDeviceBody(platform: .iPhone, note: AlsoPage.syncNote(for: sync.state))) {
            ShareLink(item: AppLinks.appStore) {
                AlsoCardButtonLabel(title: AlsoPageText.sendLink, systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PressableStyle())
        }
    }
}
#endif
