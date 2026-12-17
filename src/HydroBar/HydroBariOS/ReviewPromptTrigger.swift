//
//  ReviewPromptTrigger.swift
//  HydroBariOS
//
//  La demande d'avis App Store (spec 2026-12-17 § 3) : après la fête de
//  l'objectif, une attente d'une minute s'ouvre. Dès que l'écran est calme
//  depuis 2 secondes, on consulte `ReviewPrompt` ; s'il répond oui, on note
//  la demande et on appelle la fenêtre d'Apple. Sinon l'attente tombe,
//  jusqu'à la prochaine fête.
//
//  Debug : `-HBReview force` ignore la règle et n'enregistre rien ;
//  `-HBReview log` écrit la décision dans la console.
//

import StoreKit
import SwiftUI

struct ReviewPromptTrigger: ViewModifier {
    /// Change à chaque fête de l'objectif jouée à l'écran.
    let celebration: Int
    /// Rien n'est ouvert ni en cours sur Aujourd'hui.
    let isCalm: Bool
    let manager: HydrationManager

    @Environment(\.requestReview) private var requestReview
    /// Fin de l'attente ouverte par la dernière fête.
    @State private var waitsUntil: Date?

    private static let calmDelay: Duration = .seconds(2)
    private static let window: TimeInterval = 60
    #if DEBUG
    private static let debugMode = UserDefaults.standard.string(forKey: "HBReview")
    #endif

    private struct Pending: Equatable {
        let isWaiting: Bool
        let isCalm: Bool
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: celebration) { waitsUntil = .now.addingTimeInterval(Self.window) }
            // Relancée à chaque changement : un écran qui cesse d'être calme
            // annule les 2 secondes en cours.
            .task(id: Pending(isWaiting: waitsUntil != nil, isCalm: isCalm)) { await askWhenCalm() }
    }

    private func askWhenCalm() async {
        guard let deadline = waitsUntil, isCalm else { return }
        try? await Task.sleep(for: Self.calmDelay)
        guard !Task.isCancelled else { return }
        waitsUntil = nil
        let now = Date.now
        guard now <= deadline else { return log("attente dépassée") }
        #if DEBUG
        if Self.debugMode == "force" {
            log("forcée")
            return requestReview()
        }
        #endif
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let decision = ReviewPrompt.decision(log: manager.log, now: now, version: version,
                                             last: ReviewPrompt.lastRecord(in: .standard), calendar: .current)
        log("\(decision)")
        guard decision == .ask else { return }
        ReviewPrompt.save(.init(date: now, version: version), in: .standard)
        requestReview()
    }

    private func log(_ message: String) {
        #if DEBUG
        if Self.debugMode == "log" || Self.debugMode == "force" { print("[review] \(message)") }
        #endif
    }
}
