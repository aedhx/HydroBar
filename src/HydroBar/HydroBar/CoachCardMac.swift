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
                        .foregroundStyle(Theme.mark)
                        .accessibilityHidden(true)
                    Text(verbatim: title)
                }
                .font(Theme.Font.calloutEmphasis)
                .padding(.trailing, Self.closeSize)
                Text(verbatim: message)
                    .font(Theme.Font.callout)
                    .foregroundStyle(Theme.note)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Button(action: onAction) { Text(verbatim: action) }
                .popoverButton()
                .controlSize(.small)
                .onKeyPress(.return) { onAction(); return .handled }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) { closeButton }
        .padding(10)
        .background {
            PieceFill(RoundedRectangle(cornerRadius: Theme.Radius.control), Theme.presetFill,
                      felt: FeltFill(.rounded(FeltPopover.plate), \.plate))
        }
    }

    private static let closeSize: CGFloat = 20

    private var closeButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(Theme.Font.footnoteEmphasis)
                .foregroundStyle(Theme.note)
                .frame(width: Self.closeSize, height: Self.closeSize)
                .contentShape(Rectangle())
        }
        .popoverPlainButton()
        .onKeyPress(.return) { onDismiss(); return .handled }
        .help(dismissTitle)
        .accessibilityLabel(Text(verbatim: dismissTitle))
        // Le signe tombe sur la ligne du titre, sa zone de clic déborde un peu.
        .offset(x: 4, y: -3)
    }
}

/// L'emplacement de la plaque : sans contenu, rien du tout, ni vide ni marge.
/// Partie d'elle-même au-dessus du journal ouvert, elle s'efface sur place.
struct PopoverPlateSlot: View {
    let manager: HydrationManager
    @Binding var plates: PopoverPlateState
    /// « Choisir un moment » : l'éditeur y répondra, la proposition reste d'ici là.
    let onEditCue: (HabitCueDraft) -> Void
    @AppStorage(TodayLogView.expandedKey) private var isLogOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let content = plates.content ?? plates.vacated {
            let isGone = plates.content == nil
            plate(content)
                .opacity(isGone ? 0 : 1)
                .disabled(isGone)
                .allowsHitTesting(!isGone)
                .accessibilityHidden(isGone)
        }
    }

    @ViewBuilder
    private func plate(_ content: PopoverPlateState.Content) -> some View {
        switch content {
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
        case .presetSuggestion(let offer):
            PresetSuggestionBanner(amount: manager.presetTitle(offer.preset), replaced: manager.presetTitle(offer.replaced),
                                   onAccept: { manager.accept(offer); change { $0.dismissed() } },
                                   onDismiss: { manager.dismissSuggestion(of: offer.preset); change { $0.dismissed() } })
                .transition(.opacity)
        }
    }

    private func accept(_ advice: CoachAdvice) {
        let event = manager.acceptCoachAdvice(advice, now: manager.displayedNow)
        // Rien noté : le conseil n'est plus permis, le popover se met à jour.
        guard event != nil || advice.amountMl == nil else {
            return change {
                $0.refused()
                $0 = manager.refreshed($0, isLogOpen: isLogOpen, readsSuggestion: false)
            }
        }
        change { $0.accepted(advice, event: event, canOfferCue: manager.canOfferHabitCue, at: Date()) }
    }

    private func dismiss(_ advice: CoachAdvice) {
        manager.dismissCoachAdvice(advice, now: manager.displayedNow)
        change { $0.dismissed() }
    }

    /// L'éditeur part de l'heure du verre accepté.
    private func chooseMoment() {
        guard plates.coach.acceptsCueTap(at: Date()) else { return }
        onEditCue(manager.habitCueDraft(near: plates.coach.offeredDrinkDate))
    }

    private func change(_ change: (inout PopoverPlateState) -> Void) {
        withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) { change(&plates) }
    }
}

/// Quand relire la plaque : à l'ouverture du popover, puis une fois le manager
/// calmé (prise, réglage, note fermée, minute qu'il publie déjà) ; jamais
/// popover fermé. Posée sur tout le popover : passer par les statistiques ou
/// l'éditeur n'est pas une ouverture. Elle n'observe pas le manager
/// (`.equatable()`) : redessinée 20 fois par seconde pendant l'ajout maintenu,
/// la vue relancerait l'attente sans fin.
struct PopoverPlateClock: View, Equatable {
    let manager: HydrationManager
    /// Le journal est déplié à l'écran, sous la plaque.
    let isLogOpen: Bool
    @Binding var plates: PopoverPlateState
    @State private var journal = JournalWatch()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Une classe : la noter ne redessine rien.
    private final class JournalWatch {
        var hasChanged = true
    }

    nonisolated static func == (lhs: PopoverPlateClock, rhs: PopoverPlateClock) -> Bool {
        lhs.manager === rhs.manager && lhs.isLogOpen == rhs.isLogOpen
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onAppear {
                plates.opened()
                journal.hasChanged = true
                refresh(animated: false)
            }
            .onDisappear { plates.closed() }
            .onChange(of: isLogOpen) { refresh() }
            .onReceive(manager.$log.dropFirst()) { _ in journal.hasChanged = true }
            .onReceive(manager.objectWillChange.merge(with: manager.milestones.objectWillChange)
                .debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)) { _ in refresh() }
    }

    private func refresh(animated: Bool = true) {
        guard plates.isOpen else { return }
        let next = manager.refreshed(plates, isLogOpen: isLogOpen, readsSuggestion: journal.hasChanged)
        journal.hasChanged = false
        guard next != plates else { return }
        withAnimation(animated ? Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion) : nil) { plates = next }
    }
}
