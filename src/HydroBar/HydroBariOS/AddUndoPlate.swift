//
//  AddUndoPlate.swift
//  HydroBariOS
//
//  « +20 cl · Annuler » dans son propre emplacement, entre le contenu
//  défilant et la rangée des touches, après un ajout fait sur Aujourd'hui
//  (spec Personnalisation § 7) : toucher une touche, choisir une boisson
//  dans son menu, relâcher « Maintenir pour ajouter ». Jamais
//  pour le widget, une notification ou Raccourcis. Annuler supprime la prise
//  par le chemin normal (`removeEvent`, pierre tombale, Santé) : pas par
//  `undo()`, qui viserait la dernière action de la pile, peut-être une autre.
//

import SwiftUI
import UIKit

/// L'état de la plaque : la prise proposée à l'annulation, et le jeton qui
/// périme un minuteur dépassé.
@MainActor
final class TodayAddUndo: ObservableObject {
    @Published private(set) var event: IntakeEvent?
    /// Début et durée de la proposition en cours : le filet de décompte les lit.
    @Published private(set) var offeredAt: Date?
    /// Le décompte tourne : faux une fois la plaque expirée ou retirée (le
    /// filet reste alors vide pendant le fondu), faux aussi pour la capture
    /// `-HBToday undo` (filet figé plein).
    @Published private(set) var isCountingDown = false
    private(set) var duration: TimeInterval = 0
    private var token = 0

    /// `event` : plaque visible d'emblée (capture de recette `-HBToday undo`).
    init(event: IntakeEvent? = nil) {
        self.event = event
    }

    /// Propose d'annuler `event` ; remplace la plaque précédente et relance
    /// la durée. VoiceOver annonce la prise.
    func offer(_ event: IntakeEvent, manager: HydrationManager) {
        self.event = event
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        duration = delay
        offeredAt = Date()
        isCountingDown = true
        let text = manager.datedAddedText(for: event)
        AccessibilityNotification.Announcement(
            String(format: String(localized: "Added: %@",
                                  comment: "VoiceOver announcement after adding a drink on Today; %@ is the amount (and drink)"),
                   text)).post()
        token += 1
        let current = token
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, current == self.token else { return }
            self.event = nil
            self.isCountingDown = false
        }
    }

    /// Supprime la prise proposée. Déjà supprimée ailleurs : rien.
    func undo(_ manager: HydrationManager) {
        guard let event else { return }
        withdraw()
        manager.removeEvent(id: event.id)
    }

    /// Retire la plaque et périme son minuteur.
    func withdraw() {
        token += 1
        event = nil
        isCountingDown = false
    }
}

/// La capsule de verre : la prise, puis le bouton « Annuler ».
struct AddUndoPlate: View {
    @ObservedObject var undo: TodayAddUndo
    let manager: HydrationManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        Group {
            if let event = undo.event {
                HStack(spacing: 6) {
                    DrinkBadge(drink: manager.drink(withID: event.drinkID ?? DrinkCatalog.waterID), diameter: 32)
                    addedLabel(event)
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .monospacedDigit()
                        .foregroundStyle(Brand.labelOnDark)
                        .lineLimit(1)
                    Button { undo.undo(manager); HapticsService.shared.play(HapticPatterns.undo) } label: {
                        Text("Undo", comment: "Undo menu item")
                            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Brand.waterLight)
                            // Jamais coupé : c'est la prise qui cède la place.
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                }
                .padding(.leading, 6)
                .padding(.trailing, 4)
                .cardSurface(.pill)
                .overlay(alignment: .bottom) { if !isFelt { countdownLine } }
                .overlay { if isFelt { Color.clear.overlay(alignment: .bottom) { countdownLine }.clipShape(Capsule()) } }
                .modifier(GlassClip(shape: Capsule()))
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        // Plafonnée : au-delà, « Rückgängig » ne tient plus à côté de la prise.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.3), value: undo.event?.id)
    }

    /// La prise. Aux tailles d'accessibilité, ou avec son jour, le nom de la
    /// boisson part d'abord (sa pastille le dit déjà), puis la quantité rétrécit.
    @ViewBuilder
    private func addedLabel(_ event: IntakeEvent) -> some View {
        let text = manager.datedAddedText(for: event)
        if dynamicTypeSize.isAccessibilitySize || text != manager.addedText(for: event) {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text)
                Text(verbatim: manager.datedAddedText(for: event, namesDrink: false)).minimumScaleFactor(0.5)
            }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: text))
        } else {
            Text(verbatim: text).minimumScaleFactor(0.8)
        }
    }

    /// Le filet de décompte : 2 pt au bas de la capsule, il se vide sur la
    /// durée réelle du minuteur. Linéaire et informatif : gardé avec Réduire
    /// les animations (`.animation` ne s'arrête pas avec Réduire les animations). Relancé par `offeredAt`.
    private var countdownLine: some View {
        GeometryReader { proxy in
            TimelineView(.animation) { context in
                let elapsed = undo.offeredAt.map { context.date.timeIntervalSince($0) } ?? 0
                // Sans minuteur (capture `-HBToday undo`) : filet plein. Expiré ou
                // retiré : vide, pendant le fondu de la capsule.
                let fraction: Double = {
                    if undo.offeredAt == nil { return 1 }
                    if !undo.isCountingDown || undo.duration <= 0 { return 0 }
                    return max(0, 1 - elapsed / undo.duration)
                }()
                Capsule()
                    .fill(Brand.waterLight)
                    .frame(width: (proxy.size.width - 24) * fraction, height: 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 12)
            }
        }
        .frame(height: 2)
        .padding(.bottom, 2)
        .id(undo.offeredAt)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
