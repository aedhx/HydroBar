//
//  PastDrinkForm+Timing.swift
//  HydroBar
//
//  Quand la phrase du formulaire se lit, et quand « Ajouter » répond : jamais
//  avant que l'on ait pu relire ce qui vient de changer.
//

import SwiftUI

/// La phrase se lit après une pause : dictée, elle n'a pas de touche Entrée.
struct PhraseTiming: ViewModifier {
    let phrase: DrinkPhraseEntry
    let onPause: () -> Void

    func body(content: Content) -> some View {
        content
            .task(id: phrase.text) {
                guard phrase.isUnread, (try? await Task.sleep(for: DrinkPhraseEntry.readDelay)) != nil else { return }
                onPause()
            }
            .task {
                let language = HydrationManager.textLanguage
                await Task.detached(priority: .userInitiated) {
                    HealthAlert.prepare(language: language)
                    DrinkPhraseParser.prepare(language: language)
                }.value
            }
    }
}

/// « Ajouter » attend un instant après chaque lecture qui change le
/// formulaire ; après un refus, un choix fait à la main le rouvre.
struct FormTiming: ViewModifier {
    @Binding var phrase: DrinkPhraseEntry
    @Binding var isSettling: Bool
    let fields: DrinkPhraseEntry.Fields

    func body(content: Content) -> some View {
        content
            .onChange(of: fields) { old, new in phrase.notice(from: old, to: new) }
            .task(id: phrase.filledAt) {
                guard phrase.filledAt != nil else { return }
                isSettling = true
                guard (try? await Task.sleep(for: DrinkPhraseEntry.rereadDelay)) != nil else { return }
                isSettling = false
            }
    }
}

/// Inactif, et qui se voit : le bouton dessiné de l'iPhone ne pâlit pas seul.
struct AddingState: ViewModifier {
    let isAllowed: Bool

    func body(content: Content) -> some View {
        #if os(iOS)
        content.disabled(!isAllowed).opacity(isAllowed ? 1 : 0.4)
        #else
        content.disabled(!isAllowed)
        #endif
    }
}

/// Tenue, la touche Entrée vient d'un autre geste : elle n'ajoute jamais.
/// Sur l'iPhone, elle n'ajoute que depuis la quantité (`PastDrinkForm`).
enum ReturnKey {
    static var isHeld: Bool {
        #if os(macOS)
        isHeld(NSApp.currentEvent)
        #else
        false
        #endif
    }

    #if os(macOS)
    static func isHeld(_ event: NSEvent?) -> Bool { event?.type == .keyDown && event?.isARepeat == true }
    #endif
}
