//
//  UsageReasonPrompt.swift
//  HydroBariOS
//
//  « Qu'est-ce qui vous amène ? » pour qui a passé l'accueil sans cette
//  question (spec onboarding-pourquoi § 5), au format commun des plaques
//  (spec Accueil « Et aussi » § 7 a) : icône, titre, phrase, ✕, et les cinq
//  raisons pleine largeur à la place du bouton d'action. Un tap enregistre
//  la raison et ne touche à aucun réglage, même pour « juste voir » : elle
//  ne sert qu'au rappel. ✕ et le balayage valent « Plus tard » : la plaque
//  s'écarte pour de bon ; la raison reste modifiable dans Réglages.
//

import SwiftUI

struct UsageReasonPrompt: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        PlateView(symbol: "sparkles", symbolColor: Brand.waterLight,
                  title: UsageReasonText.question, message: UsageReasonText.plateMessage,
                  actionTitle: nil, onAction: {},
                  onDismiss: { manager.markUsageReasonAsked() },
                  dismissTitle: UsageReasonText.later) {
            VStack(spacing: 8) {
                ForEach(UsageReason.allCases, id: \.self) { reason in
                    Button { manager.setUsageReason(reason) } label: { row(reason) }
                        .buttonStyle(PressableStyle())
                }
            }
            .padding(.trailing, 6)
        }
    }

    /// Même rangée que l'accueil : texte blanc, fond discret et filet, sans
    /// le bleu d'accent du système ; même rayon que le bouton d'action.
    private func row(_ reason: UsageReason) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Text(verbatim: reason.label)
            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background { PieceFill(shape, Brand.inset, felt: FeltFill(.rounded(12), \.key)) }
            .overlay { GlassRim(shape, Brand.keyRim) }
            .contentShape(shape)
    }
}
