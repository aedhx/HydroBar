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
                       onChooseMoment: chooseMoment, onDeclineMoment: closeCueOffer)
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
            coach.accepted(CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 250), event: event, canOfferCue: true, at: .distantPast)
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
        // Rien noté : le conseil n'est plus permis, l'écran se met à jour, sans
        // autre plaque sous un second toucher.
        guard event != nil || advice.amountMl == nil else {
            changeCoach { $0.dismissed() }
            return refreshCoach()
        }
        changeCoach { $0.accepted(advice, event: event, canOfferCue: manager.canOfferHabitCue, at: Date()) }
        // « Annuler », le versement haptique : comme un ajout par une touche.
        if let event { didAdd(event) }
    }

    #if DEBUG
    /// Debug `-HBCoach accept|open` : accepte le creux 2 s après le lancement, puis
    /// (`open`) ouvre l'éditeur, par le même chemin que les boutons.
    func debugAcceptCoachLater() async {
        guard ["accept", "open"].contains(CoachDebug.mode) else { return }
        try? await Task.sleep(for: .seconds(2))
        if case .advice(let advice)? = coach.content { acceptCoach(advice) }
        guard CoachDebug.mode == "open" else { return }
        try? await Task.sleep(for: .seconds(1.5))
        chooseMoment()
    }
    #endif

    private func dismissCoach(_ advice: CoachAdvice) {
        closePlateWindow()
        manager.dismissCoachAdvice(advice, now: manager.displayedNow)
        changeCoach { $0.dismissed() }
        refreshCoach()
    }

    /// L'éditeur part de l'heure du verre accepté.
    private func chooseMoment() {
        guard coach.acceptsCueTap(at: Date()) else { return }
        let draft = manager.habitCueDraft(near: coach.offeredDrinkDate)
        closeCueOffer()
        cueDraft = draft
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
/// (synchro et réglages reçus compris), dès qu'un avis médical est choisi ou
/// levé, et à la minute, que le manager publie déjà. Pas de minuterie de
/// plus. Porte aussi la feuille du déclic.
struct CoachClock: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @Binding var cueDraft: HabitCueDraft?
    let refresh: (_ animated: Bool) -> Void

    private var minute: Int { Int(manager.displayedNow.timeIntervalSinceReferenceDate / 60) }

    func body(content: Content) -> some View {
        content
            .sheet(item: $cueDraft) { HabitCueEditor(manager: manager, draft: $0) }
            .onChange(of: minute, initial: true) { old, new in refresh(old != new) }
            .onChange(of: manager.goalSuggestionsAreOff) { refresh(true) }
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
