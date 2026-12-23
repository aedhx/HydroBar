//
//  WatchBridge.swift
//  HydroBariOS
//
//  La liaison avec la montre (spec Apple Watch § 3) : reçoit sa file de
//  gestes, l'applique au journal, et lui envoie l'état après chaque écriture
//  de l'instantané des widgets. `sendMessage`, depuis la montre, réveille
//  l'app en arrière-plan : tout passe donc par l'AppDelegate, sans écran.
//

import Combine
import os
import UIKit
import WatchConnectivity

@MainActor
final class WatchBridge: NSObject {
    static let shared = WatchBridge()

    /// Plusieurs écritures rapprochées ne font qu'un envoi.
    private static let sendDelay: TimeInterval = 0.5
    nonisolated private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "watch")

    private let complicationMark = WatchComplicationMark(defaults: .standard)
    private var subscriptions: Set<AnyCancellable> = []
    private var didActivationFail = false
    private var isSendPending = false
    private var backgroundTask = UIBackgroundTaskIdentifier.invalid

    private var session: WCSession { .default }

    /// `isPaired` et `isWatchAppInstalled` ne valent que session activée.
    private var canSend: Bool {
        WCSession.isSupported() && session.activationState == .activated && session.isPaired && session.isWatchAppInstalled
    }

    /// Pendant le lancement, en arrière-plan compris : le système livre
    /// ensuite ce qui a réveillé l'app. Sans effet sur un iPad.
    func activate() {
        guard WCSession.isSupported(), subscriptions.isEmpty else { return }
        NotificationCenter.default.publisher(for: .hydrationSnapshotWritten)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.scheduleSend() } }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.retryActivation() } }
            .store(in: &subscriptions)
        session.delegate = self
        session.activate()
    }

    /// Seulement après un échec : au lancement, la première activation est
    /// encore en route quand l'app devient active, et un changement de montre
    /// se termine par `sessionDidDeactivate`.
    private func retryActivation() {
        guard didActivationFail, session.activationState != .activated else { return }
        didActivationFail = false
        session.activate()
    }

    private func activationCompleted(_ state: WCSessionActivationState) {
        didActivationFail = state != .activated
        scheduleSend()
    }

    // MARK: - Envoyer l'état

    /// L'état est lu au moment de l'envoi, pas à celui de la demande : un seul
    /// envoi prévu suffit. L'app peut passer en arrière-plan entre-temps
    /// (verre noté depuis un rappel, message de la montre) : on demande au
    /// système de la laisser finir.
    private func scheduleSend() {
        guard canSend, !isSendPending else { return }
        isSendPending = true
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "WatchState") { [weak self] in
            MainActor.assumeIsolated { self?.endBackgroundTask() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.sendDelay) { [weak self] in
            guard let self else { return }
            isSendPending = false
            sendState()
            endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    private func sendState() {
        guard canSend, let state = HydrationManager.shared.watchState() else { return }
        let message = WatchPayload.encode(state)
        guard !message.isEmpty else { return }
        do {
            try session.updateApplicationContext(message)
        } catch {
            Self.logger.error("État non transmis à la montre: \(error.localizedDescription, privacy: .public)")
        }
        updateComplication(with: message, state: state)
    }

    /// Le contexte attend le bon vouloir du système ; ce canal-ci réveille la
    /// montre, un nombre limité de fois par jour. D'où un envoi seulement
    /// quand la complication change.
    private func updateComplication(with message: [String: Any], state: WatchState) {
        guard session.isComplicationEnabled, session.remainingComplicationUserInfoTransfers > 0,
              complicationMark.isNews(state) else { return }
        // Seul le dernier état compte : ceux qui attendent encore ne servent plus.
        session.outstandingUserInfoTransfers.forEach { $0.cancel() }
        session.transferCurrentComplicationUserInfo(message)
        complicationMark.noteShown(state)
    }

    // MARK: - Recevoir la file

    /// - Returns: le message à répondre, vide si rien n'est confirmé.
    private func reply(to outbox: WatchOutbox) -> [String: Any] {
        guard let state = HydrationManager.shared.applyWatchOutbox(outbox) else { return [:] }
        let message = WatchPayload.encode(state)
        // L'app de la montre redessine sa complication : l'envoi groupé qui
        // suit l'écriture n'a plus rien à lui apprendre.
        if !message.isEmpty { complicationMark.noteReply(state, to: outbox) }
        return message
    }

    /// File remise par le système, sans réponse possible : l'état la confirme,
    /// même quand elle n'avait rien de neuf. Rien de confirmé, rien n'est
    /// envoyé : la montre renverrait sa file à chaque état, sans fin.
    private func receive(_ outbox: WatchOutbox) {
        guard HydrationManager.shared.applyWatchOutbox(outbox) != nil else { return }
        scheduleSend()
    }
}

// MARK: - Rappels de la session

/// Appelés sur une file de WatchConnectivity : le message se lit là, le
/// journal se touche sur le fil principal.
extension WatchBridge: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: (any Error)?) {
        if let error {
            Self.logger.error("Session de la montre non activée: \(error.localizedDescription, privacy: .public)")
        }
        DispatchQueue.main.async { self.activationCompleted(activationState) }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// Changement de montre : la session repart avec la nouvelle, dont la
    /// complication n'a encore rien reçu.
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        DispatchQueue.main.async {
            self.complicationMark.forget()
            self.session.activate()
        }
    }

    /// App de la montre installée, complication posée : l'état part tout de suite.
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.complicationMark.watchStateChanged(isAppInstalled: self.session.isWatchAppInstalled,
                                                    isComplicationEnabled: self.session.isComplicationEnabled)
            self.scheduleSend()
        }
    }

    /// Seule la complication reçoit des envois de ce type.
    nonisolated func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?) {
        guard let error else { return }
        Self.logger.error("Complication de la montre non prévenue: \(error.localizedDescription, privacy: .public)")
        guard let state = WatchPayload.state(from: userInfoTransfer.userInfo) else { return }
        DispatchQueue.main.async { self.complicationMark.transferFailed(state) }
    }

    /// Toujours une réponse, même vide, et sans attendre : la montre
    /// abandonne après un délai, puis passe par `transferUserInfo`.
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        guard let outbox = WatchPayload.outbox(from: message) else { return replyHandler([:]) }
        DispatchQueue.main.async { replyHandler(self.reply(to: outbox)) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let outbox = WatchPayload.outbox(from: userInfo) else { return }
        DispatchQueue.main.async { self.receive(outbox) }
    }
}
