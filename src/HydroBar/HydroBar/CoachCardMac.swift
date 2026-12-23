//
//  CoachCardMac.swift
//  HydroBar
//
//  La plaque du popover (spec Coach § A2) : le conseil du coach, « En faire
//  une habitude ? » après un creux accepté, ou la touche suggérée. Une seule
//  à la fois, sous « Maintenir pour ajouter » : ni l'anneau, ni les touches,
//  ni ce bouton ne bougent quand elle arrive ou s'en va.
//

import Combine
import SwiftUI

/// Une icône, un titre, une phrase, un geste et ✕. Des textes, pas le
/// manager : les tests la mesurent dans les neuf langues.
struct CoachCardMac: View {
    let symbol: String
    let title: String
    let message: String
    let action: String
    let onAction: () -> Void
    let onDismiss: () -> Void

    private var dismissTitle: String { String(localized: "No Thanks", comment: "Preset suggestion: dismiss") }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                // ✕ et l'icône ne partagent que la ligne du titre : la phrase a toute la largeur.
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: symbol)
                        .foregroundStyle(Theme.water)
                        .accessibilityHidden(true)
                    Text(verbatim: title)
                }
                .font(Theme.Font.calloutEmphasis)
                .padding(.trailing, Self.closeSize)
                Text(verbatim: message)
                    .font(Theme.Font.callout)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Button(action: onAction) { Text(verbatim: action) }
                .controlSize(.small)
                .onKeyPress(.return) { onAction(); return .handled }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) { closeButton }
        .padding(10)
        .background(Theme.presetFill, in: RoundedRectangle(cornerRadius: Theme.Radius.control))
    }

    private static let closeSize: CGFloat = 20

    private var closeButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(Theme.Font.footnoteEmphasis)
                .foregroundStyle(.secondary)
                .frame(width: Self.closeSize, height: Self.closeSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onKeyPress(.return) { onDismiss(); return .handled }
        .help(dismissTitle)
        .accessibilityLabel(Text(verbatim: dismissTitle))
        // Le signe tombe sur la ligne du titre, sa zone de clic déborde un peu.
        .offset(x: 4, y: -3)
    }
}

/// L'emplacement de la plaque : sans contenu, rien du tout, ni vide ni marge.
struct PopoverPlateSlot: View {
    let manager: HydrationManager
    @Binding var plates: PopoverPlateState
    let onEditCue: (HabitCueDraft) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch plates.content {
        case .coach(.advice(let advice)):
            CoachCardMac(symbol: CoachText.symbol(advice.kind), title: CoachText.title(advice), message: CoachText.message(advice),
                         action: CoachText.action(advice, format: manager.displayValue(for:)),
                         onAction: { accept(advice) }, onDismiss: { dismiss(advice) })
                .id(advice.kind)
                .transition(.opacity)
        case .coach(.cueOffer):
            CoachCardMac(symbol: "repeat", title: CoachText.cueOfferTitle, message: CoachText.cueOfferMessage,
                         action: CoachText.chooseMoment, onAction: chooseMoment, onDismiss: { change { $0.closeCueOffer() } })
                .id("cue")
                .transition(.opacity)
        case .presetSuggestion:
            PresetSuggestionBanner(manager: manager)
        case nil:
            EmptyView()
        }
    }

    private func accept(_ advice: CoachAdvice) {
        let event = manager.acceptCoachAdvice(advice, now: manager.displayedNow)
        // Rien noté : le conseil n'est plus permis, le popover se met à jour.
        guard event != nil || advice.amountMl == nil else { return change { $0 = manager.refreshed($0) } }
        change { $0.accepted(advice, event: event, canOfferCue: manager.canOfferHabitCue, at: Date()) }
    }

    private func dismiss(_ advice: CoachAdvice) {
        manager.dismissCoachAdvice(advice, now: manager.displayedNow)
        change { $0.dismissed() }
    }

    /// L'éditeur part de l'heure du verre accepté.
    private func chooseMoment() {
        guard plates.coach.acceptsCueTap(at: Date()) else { return }
        let draft = manager.habitCueDraft(near: plates.coach.offeredDrinkDate)
        plates.closeCueOffer()
        onEditCue(draft)
    }

    private func change(_ change: (inout PopoverPlateState) -> Void) {
        withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) { change(&plates) }
    }
}

/// Quand relire la plaque : à l'ouverture du popover, puis une fois le manager
/// calmé (prise, réglage, note fermée, minute qu'il publie déjà). Il n'observe
/// pas le manager (`.equatable()`) : redessinée 20 fois par seconde pendant
/// l'ajout maintenu, la vue relancerait l'attente sans fin.
struct PopoverPlateClock: View, Equatable {
    let manager: HydrationManager
    @Binding var plates: PopoverPlateState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated static func == (lhs: PopoverPlateClock, rhs: PopoverPlateClock) -> Bool {
        lhs.manager === rhs.manager
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onAppear {
                plates.reopened()
                plates = manager.refreshed(plates)
            }
            .onReceive(manager.objectWillChange.merge(with: manager.milestones.objectWillChange)
                .debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)) { _ in
                let next = manager.refreshed(plates)
                guard next != plates else { return }
                withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) { plates = next }
            }
    }
}
