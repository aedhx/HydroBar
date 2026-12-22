//
//  MilestoneOverlay.swift
//  HydroBariOS
//
//  La carte d'un jalon, en plein écran (spec Cartes en feutrine § 1.6) : elle
//  entre avec un léger rebond, Partager et Fermer dessous. Ce qu'on voit est
//  l'image partagée, rendue une fois. La phrase de rappel de la raison d'usage
//  reste à l'écran, hors de la carte. Rouverte depuis la feuille Série
//  (`celebrates: false`) : ni gerbe, ni haptique, ni annonce.
//  Réduire les animations : fondu seul.
//

import SwiftUI

struct MilestoneOverlay: View {
    let milestone: Milestone
    /// Les parts des 7 derniers jours, lues à l'ouverture.
    let shares: [Double]
    /// Phrase de rappel de la raison d'usage ; `nil` sans raison ou pour « juste voir ».
    let recall: String?
    var celebrates = true
    let onClose: () -> Void

    @State private var card: CGImage?
    @State private var appeared = false
    @State private var burst = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Presque opaque, jusqu'aux bords de l'écran : la carte ne se mêle
            // pas à ce qu'il y a dessous. Il s'assombrit avec l'entrée de la
            // carte, au lieu de tomber d'un coup pendant qu'elle se rend.
            Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.97)
                .ignoresSafeArea()
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.25), value: appeared)
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            // Posée sur un fond vide : plus grande que l'écran, elle donnerait
            // sa largeur à la pile, et la carte et la phrase seraient coupées.
            Color.clear
                .overlay { CelebrationBurst(trigger: burst).frame(width: 900, height: 900) }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            VStack(spacing: 18) {
                picture
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.86)
                if let recall {
                    Text(verbatim: recall)
                        .font(BrandFonts.text(16, weight: .medium, relativeTo: .callout))
                        .foregroundStyle(Brand.waterLight)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { buttons }
                    VStack(spacing: 10) { buttons }
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            }
            // Aux plus grandes tailles, le texte laisserait trop peu à la carte.
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .opacity(appeared ? 1 : 0)
        }
        .accessibilityAddTraits(.isModal)
        // Dans la feuille Série, le geste d'échappement ferme la carte, pas la feuille.
        .accessibilityAction(.escape, onClose)
        // Coupé avec « Vibrations » (spec Sensations § 9).
        .gatedSensoryFeedback(.success, trigger: appeared, condition: { _, new in new && celebrates })
        .task { await open() }
    }

    /// La carte, lue d'un bloc par VoiceOver : titre et phrase.
    @ViewBuilder
    private var picture: some View {
        Group {
            if let card {
                Image(decorative: card, scale: 1)
                    .resizable()
                    .aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 14)
            } else {
                Color.clear.aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
            }
        }
        .frame(maxWidth: 420)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(milestone.title). \(milestone.subtitle)"))
        .accessibilityAddTraits(.isImage)
    }

    @ViewBuilder
    private var buttons: some View {
        if let card {
            let image = Image(decorative: card, scale: 1)
            ShareLink(item: image, preview: SharePreview(Text(verbatim: milestone.title), image: image)) {
                Text("Share", comment: "Share a milestone card")
            }
            .buttonStyle(PressableStyle())
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(Capsule().fill(Brand.action))
            .foregroundStyle(.white)
        }
        Button(action: onClose) {
            Text("Close", comment: "Close button for a celebration or a note")
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(Capsule().fill(Brand.glassControl))
        .foregroundStyle(Brand.labelOnDark)
    }

    /// Rend la carte, puis fait entrer le fond et la carte : l'image doit être
    /// en place avant que rien ne bouge (le rendu occupe le fil principal).
    private func open() async {
        guard card == nil else { return }
        card = FeltCardRenderer.image(MilestoneCard(milestone: milestone, shares: shares))
        await Task.yield()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Brand.springy) { appeared = true }
        guard celebrates else { return }
        if !reduceMotion { burst += 1 }
        AccessibilityNotification.Announcement(
            String(localized: "Milestone reached: \(milestone.title)",
                   comment: "VoiceOver announcement of a milestone")
        ).post()
    }
}
