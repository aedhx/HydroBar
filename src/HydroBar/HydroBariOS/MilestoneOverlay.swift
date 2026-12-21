//
//  MilestoneOverlay.swift
//  HydroBariOS
//
//  Le palier 2 (spec § 7.3) : médaillon en verre, gerbe, Partager, Fermer.
//  Sous le titre, la phrase de rappel de la raison d'usage, s'il y en a une ;
//  elle ne figure pas sur l'image partagée (MilestoneShareCard).
//  Réduire les animations : fondu seul, sans gerbe ni effet d'échelle ;
//  l'haptique reste.
//

import SwiftUI

struct MilestoneOverlay: View {
    let milestone: Milestone
    /// Phrase de rappel de la raison d'usage ; `nil` sans raison ou pour « juste voir ».
    let recall: String?
    let onClose: () -> Void
    @State private var appeared = false
    @State private var burst = 0
    @State private var shareImage: Image?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // matDeep est déjà translucide (0,72) : on l'empile sur un fond sombre
            // presque opaque pour que le texte ne se mêle pas à l'écran dessous.
            Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.94)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            CelebrationBurst(trigger: burst)
                .frame(width: 900, height: 900)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            VStack(spacing: 16) {
                MilestoneBadge(milestone: milestone, size: 180)
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.6)
                Text(verbatim: milestone.title)
                    .font(BrandFonts.display(28, weight: .bold, relativeTo: .title))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.center)
                if let recall {
                    Text(verbatim: recall)
                        .font(BrandFonts.text(16, weight: .medium, relativeTo: .callout))
                        .foregroundStyle(Brand.waterLight)
                        .multilineTextAlignment(.center)
                }
                Text(verbatim: milestone.subtitle)
                    .font(BrandFonts.text(17, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark2)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    if let shareImage {
                        ShareLink(item: shareImage,
                                  preview: SharePreview(Text(verbatim: milestone.title), image: shareImage)) {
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
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
                .padding(.top, 8)
            }
            .padding(32)
            .opacity(appeared ? 1 : 0)
        }
        .accessibilityAddTraits(.isModal)
        // Coupé avec « Vibrations » (spec Sensations § 9).
        .gatedSensoryFeedback(.success, trigger: appeared, condition: { _, new in new })
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Brand.uiCurve(0.5)) { appeared = true }
            if !reduceMotion { burst += 1 }
            AccessibilityNotification.Announcement(
                String(localized: "Milestone reached: \(milestone.title)",
                       comment: "VoiceOver announcement of a milestone")
            ).post()
            shareImage = MilestoneShareCard.image(for: milestone)
        }
    }
}
