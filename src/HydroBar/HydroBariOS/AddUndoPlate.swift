//
//  AddUndoPlate.swift
//  HydroBariOS
//
//  « +20 cl · Annuler » sous la légende de l'anneau, après un ajout fait
//  sur Aujourd'hui (spec Personnalisation § 7) : toucher une touche, choisir
//  une boisson dans son menu, relâcher « Maintenir pour ajouter ». Jamais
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
    private var token = 0

    /// `event` : plaque visible d'emblée (capture de recette `-HBToday undo`).
    init(event: IntakeEvent? = nil) {
        self.event = event
    }

    /// Propose d'annuler `event` ; remplace la plaque précédente et relance
    /// la durée. VoiceOver annonce la prise.
    func offer(_ event: IntakeEvent, manager: HydrationManager) {
        self.event = event
        let text = manager.addedText(for: event)
        AccessibilityNotification.Announcement(
            String(format: String(localized: "Added: %@",
                                  comment: "VoiceOver announcement after adding a drink on Today; %@ is the amount (and drink)"),
                   text)).post()
        token += 1
        let current = token
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, current == self.token else { return }
            self.event = nil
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
    }
}

/// La capsule de verre : la prise, puis le bouton « Annuler ».
struct AddUndoPlate: View {
    @ObservedObject var undo: TodayAddUndo
    let manager: HydrationManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let event = undo.event {
                HStack(spacing: 6) {
                    Text(verbatim: manager.addedText(for: event))
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .monospacedDigit()
                        .foregroundStyle(Brand.labelOnDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Button { undo.undo(manager) } label: {
                        Text("Undo", comment: "Undo menu item")
                            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Brand.waterLight)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                }
                .padding(.leading, 16)
                .padding(.trailing, 4)
                // Posée sur le journal : un fond plein sous le verre, pour que
                // les lignes ne se lisent pas à travers.
                .background(Capsule().fill(Color(red: 0.10, green: 0.14, blue: 0.19)))
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.3), value: undo.event?.id)
    }
}
