//
//  TodayView+Coach.swift
//  HydroBariOS
//
//  Le coach sur Aujourd'hui (spec Coach § A2 et A3) : quand relire le
//  conseil, et les gestes de sa plaque. Elle se place sous l'anneau, en
//  Essentiel comme en Complet : ni l'anneau ni les touches ne bougent.
//

import Combine
import SwiftUI

extension TodayView {
    static let coachAnchor = "coach"

    @ViewBuilder
    var coachPlate: some View {
        if shownPlate == .coach, let content = coach.content {
            CoachPlate(content: content, format: manager.displayValue(for:),
                       onAccept: acceptCoach, onDismiss: dismissCoach,
                       onChooseMoment: {
                           let draft = manager.habitCueDraft(near: manager.displayedNow)
                           closeCueOffer()
                           cueDraft = draft
                       },
                       onDeclineMoment: closeCueOffer)
                .transition(.opacity)
                .id(Self.coachAnchor)
        }
    }

    /// Relit le conseil : au retour sur l'écran, à chaque changement du
    /// journal et à la minute (`CoachClock`), jamais pendant un rendu.
    func refreshCoach(animated: Bool = true) {
        #if DEBUG
        // `-HBCoach cue` : la dernière prise du jour tient lieu de creux accepté.
        if CoachDebug.mode == "cue", !animated, let event = manager.todayEvents.first {
            coach.accepted(CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 250), event: event, canOfferCue: true)
        }
        #endif
        changeCoach(animated: animated) {
            $0.update(advice: manager.coachAdvice(now: manager.displayedNow), todayEvents: manager.todayEvents,
                      canOfferCue: manager.canOfferHabitCue)
        }
    }

    private func acceptCoach(_ advice: CoachAdvice) {
        closePlateWindow()
        let event = manager.acceptCoachAdvice(advice, now: manager.displayedNow)
        changeCoach { $0.accepted(advice, event: event, canOfferCue: manager.canOfferHabitCue) }
        // « Annuler », le versement haptique : comme un ajout par une touche.
        if let event { didAdd(event) }
    }

    #if DEBUG
    /// Debug `-HBCoach accept` : accepte le creux 2 s après le lancement, par le même chemin que le bouton.
    func debugAcceptCoachLater() async {
        guard CoachDebug.mode == "accept" else { return }
        try? await Task.sleep(for: .seconds(2))
        if case .advice(let advice)? = coach.content { acceptCoach(advice) }
    }
    #endif

    private func dismissCoach(_ advice: CoachAdvice) {
        closePlateWindow()
        manager.dismissCoachAdvice(advice, now: manager.displayedNow)
        refreshCoach()
    }

    private func closeCueOffer() {
        closePlateWindow()
        changeCoach { $0.closeCueOffer() }
    }

    /// Le contenu change sur la courbe des plaques ; rien ne glisse au lancement.
    private func changeCoach(animated: Bool = true, _ change: (inout CoachPlateState) -> Void) {
        var next = coach
        change(&next)
        if next != coach {
            withAnimation(reduceMotion || !animated ? nil : Self.plateCurve) { coach = next }
        }
        updateShownPlate(animated: animated)
    }
}

/// Quand relire le conseil : à l'ouverture, à chaque changement du journal
/// (synchro et réglages reçus compris) et à la minute, que le manager publie
/// déjà. Pas de minuterie de plus. Porte aussi la feuille du déclic.
struct CoachClock: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @Binding var cueDraft: HabitCueDraft?
    let refresh: (_ animated: Bool) -> Void

    private var minute: Int { Int(manager.displayedNow.timeIntervalSinceReferenceDate / 60) }

    func body(content: Content) -> some View {
        content
            .sheet(item: $cueDraft) { HabitCueEditor(manager: manager, draft: $0) }
            .onChange(of: minute, initial: true) { old, new in refresh(old != new) }
            // `$log` publie avant l'affectation : on lit le journal au tour suivant.
            .onReceive(manager.$log.dropFirst().receive(on: RunLoop.main)) { _ in refresh(true) }
    }
}

extension Optional where Wrapped == HabitCueDraft {
    /// Debug `-HBCoach editor` : l'éditeur du déclic s'ouvre au lancement (captures).
    static var atLaunch: HabitCueDraft? {
        #if DEBUG
        CoachDebug.mode == "editor" ? HydrationManager.shared.habitCueDraft() : nil
        #else
        nil
        #endif
    }
}
