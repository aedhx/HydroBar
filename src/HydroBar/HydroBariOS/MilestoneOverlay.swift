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
//  Un glissé vers le bas ferme aussi la carte (règle dans Core, `CardSwipe`).
//
//  Rien ne se ferme ni ne se partage avant la fin de l'entrée (`isReady`) : un
//  toucher mis en attente pendant le rendu fermerait la carte sans qu'on l'ait vue.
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
    /// L'entrée est finie : les touchers agissent.
    @State private var isReady = false
    /// La carte suit le doigt vers le bas, puis revient d'un ressort.
    @GestureState(resetTransaction: Transaction(animation: Brand.springy)) private var dragOffset: CGFloat = 0
    /// Où la carte a été lâchée pour se fermer : elle s'efface sur place.
    @State private var releasedOffset: CGFloat?
    @AccessibilityFocusState private var isCardFocused: Bool
    @Environment(\.isFelt) private var isFelt
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Retient les touchers dès la première image, quand le fond est
            // encore transparent : une vue à opacité nulle les laisserait passer, et
            // un second appui sur « + » ajouterait une prise à l'écran du dessous.
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture(perform: close)
                .accessibilityHidden(true)
            // Presque opaque, jusqu'aux bords de l'écran : la carte ne se mêle
            // pas à ce qu'il y a dessous. Il s'assombrit avec l'entrée de la
            // carte, au lieu de tomber d'un coup pendant qu'elle se rend.
            Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.97)
                .ignoresSafeArea()
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.25), value: appeared)
                .allowsHitTesting(false)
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
            .offset(y: reduceMotion ? 0 : releasedOffset ?? dragOffset)
            .allowsHitTesting(isReady)
        }
        // Partout sur l'écran, fond compris. Ni prioritaire ni simultané :
        // Partager et Fermer passent avant lui.
        .gesture(swipeDown, including: isReady ? .all : .subviews)
        // Un conteneur : sans lui, `isModal` et l'échappement n'ont pas
        // d'élément à eux où se poser.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        // Dans la feuille Série, le geste d'échappement ferme la carte, pas la feuille.
        .accessibilityAction(.escape, close)
        // Coupé avec « Vibrations » (spec Sensations § 9).
        .gatedSensoryFeedback(.success, trigger: appeared, condition: { _, new in new && celebrates })
        .task { await open() }
        .alwaysOnDark()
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
        .accessibilityFocused($isCardFocused)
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
            .background { buttonPiece(Brand.action, \.action) }
            .foregroundStyle(.white)
        }
        Button(action: close) {
            Text("Close", comment: "Close button for a celebration or a note")
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background { buttonPiece(Brand.glassControl, \.key) }
        .foregroundStyle(Brand.labelOnDark)
    }

    /// La carte est toujours sur fond sombre, sans thème : le choix se fait ici, hors d'elle.
    @ViewBuilder
    private func buttonPiece(_ color: Color, _ role: KeyPath<FeltPalette, FeltTone>) -> some View {
        if isFelt { FeltFill(.capsule, role, lift: .badge) } else { Capsule().fill(color) }
    }

    /// Le même effet que « Fermer ». VoiceOver a le geste d'échappement.
    private var swipeDown: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .updating($dragOffset) { value, offset, _ in offset = CardSwipe.offset(for: value.translation) }
            // Rouverte pendant sa sortie, la carte suit de nouveau le doigt.
            .onChanged { _ in if releasedOffset != nil { releasedOffset = nil } }
            .onEnded { value in
                guard CardSwipe.closes(translation: value.translation, velocity: value.velocity.height) else { return }
                releasedOffset = CardSwipe.offset(for: value.translation)
                close()
            }
    }

    /// Jamais avant la fin de l'entrée. `isReady` reste vrai : rouverte pendant
    /// son fondu de sortie, la carte reprend cet état et doit encore répondre.
    /// Une seconde fermeture est sans effet chez les appelants.
    private func close() {
        guard isReady else { return }
        onClose()
    }

    /// Rend la carte, puis fait entrer le fond et la carte : l'image doit être
    /// en place avant que rien ne bouge (le rendu occupe le fil principal).
    private func open() async {
        // État repris d'une carte qui sortait : elle est déjà rendue et visible.
        guard !appeared else {
            isReady = true
            withAnimation(Brand.springy) { releasedOffset = nil }
            return
        }
        if card == nil {
            card = FeltCardRenderer.image(MilestoneCard(milestone: milestone, shares: shares))
        }
        await Task.yield()
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Brand.springy) {
            appeared = true
        } completion: {
            isReady = true
            // VoiceOver arrive sur la carte, rouverte ou célébrée.
            isCardFocused = true
        }
        guard celebrates else { return }
        if !reduceMotion { burst += 1 }
        var announcement = AttributedString(String(localized: "Milestone reached: \(milestone.title)",
                                                   comment: "VoiceOver announcement of a milestone"))
        // Prioritaire : l'arrivée du focus sur la carte la couperait.
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
