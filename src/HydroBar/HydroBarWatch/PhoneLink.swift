//
//  PhoneLink.swift
//  HydroBarWatch
//
//  La liaison avec l'iPhone (spec Apple Watch § 3). Mince : `WatchCourier`
//  décide quand et par où envoyer, `WatchLedger` ce que devient la file.
//

import os
import WatchConnectivity
import WatchKit

@MainActor
final class PhoneLink: NSObject {
    static let shared = PhoneLink()

    nonisolated private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "watch")

    private var courier = WatchCourier()
    private var isOnScreen = false
    private var activation = WatchActivation()
    private var contentPending: NSKeyValueObservation?
    /// Gardées tant que la session a quelque chose à livrer : l'app pourrait
    /// s'endormir avant de l'avoir enregistré.
    private var backgroundTasks: [WKRefreshBackgroundTask] = []
    /// Ce que montre l'image de l'app gardée par le système.
    private var picturedFace: WatchFace?

    private var session: WCSession { .default }
    private var store: WatchStore { .shared }

    /// Avant l'activation, les autres propriétés de la session ne valent rien.
    private var link: WatchCourier.Link {
        guard session.activationState == .activated else {
            return WatchCourier.Link(isActivated: false, isReachable: false, isOnScreen: isOnScreen, transfers: [])
        }
        return WatchCourier.Link(isActivated: true, isReachable: session.isReachable, isOnScreen: isOnScreen,
                                 transfers: session.outstandingUserInfoTransfers.compactMap { WatchPayload.outbox(from: $0.userInfo) })
    }

    /// Au lancement, en arrière-plan compris : la session livre ensuite ce qui
    /// a réveillé l'app. Rappelée au retour à l'écran et à chaque tâche de
    /// fond, elle réessaie une activation échouée, jamais une activation en route.
    func activate() {
        if session.delegate == nil {
            picturedFace = store.face
            session.delegate = self
            contentPending = session.observe(\.hasContentPending) { @Sendable [weak self] _, _ in
                DispatchQueue.main.async { self?.finishBackgroundTasks() }
            }
        } else {
            guard session.activationState != .activated, activation.retry() else { return }
        }
        session.activate()
    }

    /// Siri et le bouton Action lancent parfois l'app : la file ne part, et
    /// l'état reçu ne se lit, qu'une fois la session activée. Passé `limit`,
    /// ou si l'activation échoue, la file attend sur le disque.
    func connect(within limit: Duration) async {
        activate()
        let deadline = ContinuousClock.now.advanced(by: limit)
        while session.activationState != .activated, !activation.hasFailed, .now < deadline {
            // Exécution annulée : ne plus attendre.
            guard (try? await Task.sleep(for: .milliseconds(50))) != nil else { break }
        }
        readLatestContext()
        // Sans effet si l'activation vient de l'envoyer.
        send(.gesture)
    }

    private func activationCompleted(_ state: WCSessionActivationState) {
        let retries = activation.completed(isActivated: state == .activated, isOnScreen: isOnScreen)
        readLatestContext()
        send(.activated)
        // Sans session, rien ne sera livré.
        finishBackgroundTasks(evenIfPending: activation.hasFailed)
        if retries { activate() }
    }

    /// Une seule source, `scenePhase` : l'app est visible et répond, ou non.
    /// Poignet baissé, elle peut s'endormir avant que l'iPhone réponde.
    func screenChanged(isActive: Bool) {
        isOnScreen = isActive
        guard isActive else {
            picturedFace = store.face
            return send(.leaving)
        }
        activation.opened()
        activate()
        readLatestContext()
        store.refresh()
        send(.opened)
    }

    // MARK: - Envoyer la file

    func send(_ trigger: WatchCourier.Trigger) {
        guard let ledger = store.ledger else { return }
        let sending = courier.plan(trigger, ledger: ledger, link: link)
        let message = WatchPayload.encode(ledger.outbox)
        if let number = sending.message { post(message, number: number) }
        if sending.transfer { transfer(message) }
    }

    /// Les réponses arrivent sur une file de WatchConnectivity, d'où
    /// `nonisolated`.
    nonisolated private func post(_ message: [String: Any], number: Int) {
        WCSession.default.sendMessage(message, replyHandler: { reply in
            let state = WatchPayload.state(from: reply)
            DispatchQueue.main.async {
                self.courier.answered(number)
                if let state { self.store.receive(state) }
            }
        }, errorHandler: { error in
            Self.logger.error("Message sans réponse de l'iPhone: \(error.localizedDescription, privacy: .public)")
            DispatchQueue.main.async { self.messageFailed(number) }
        })
    }

    private func messageFailed(_ number: Int) {
        guard let ledger = store.ledger,
              courier.failed(number, ledger: ledger, link: link, now: Date(), calendar: .current) else { return }
        transfer(WatchPayload.encode(ledger.outbox))
    }

    /// L'envoi continue si l'app de la montre s'arrête. App de l'iPhone fermée,
    /// Apple promet la file « on next launch », pas un réveil : à vérifier sur
    /// une montre, car Siri et le bouton Action n'ont sans doute que ce canal
    /// (recette, « Ce qui n'a jamais tourné »). Les précédentes ne servent
    /// plus : celle-ci porte toute la file.
    private func transfer(_ message: [String: Any]) {
        session.outstandingUserInfoTransfers.forEach { $0.cancel() }
        session.transferUserInfo(message)
    }

    // MARK: - Recevoir l'état

    /// Le dernier contexte reçu reste lisible : il rattrape un état arrivé
    /// quand la montre ne pouvait pas encore l'enregistrer.
    func readLatestContext() {
        guard session.activationState == .activated,
              let state = WatchPayload.state(from: session.receivedApplicationContext) else { return }
        store.receive(state)
    }

    nonisolated private func deliver(_ message: [String: Any]) {
        let state = WatchPayload.state(from: message)
        DispatchQueue.main.async {
            if let state {
                self.store.receive(state)
                self.send(.stateDelivered)
            }
            self.finishBackgroundTasks()
        }
    }

    // MARK: - Tâches de fond

    func hold(_ task: WKWatchConnectivityRefreshBackgroundTask) {
        activate()
        backgroundTasks.append(task)
        // Le temps accordé s'achève : une tâche jamais terminée ferait fermer l'app.
        task.expirationHandler = { @Sendable [weak self] in
            DispatchQueue.main.async { self?.finishBackgroundTasks(evenIfPending: true) }
        }
        finishBackgroundTasks()
    }

    private func finishBackgroundTasks(evenIfPending: Bool = false) {
        guard !backgroundTasks.isEmpty,
              evenIfPending || (session.activationState == .activated && !session.hasContentPending) else { return }
        // Une nouvelle image seulement si elle montre autre chose : le système les compte.
        let face = store.face
        backgroundTasks.forEach { $0.setTaskCompletedWithSnapshot(face != picturedFace) }
        picturedFace = face
        backgroundTasks = []
    }
}

// MARK: - Rappels de la session

/// Appelés sur une file série de WatchConnectivity : le message se lit là, le
/// reste se fait sur le fil principal.
extension PhoneLink: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: (any Error)?) {
        if let error {
            Self.logger.error("Session de l'iPhone non activée: \(error.localizedDescription, privacy: .public)")
        }
        DispatchQueue.main.async { self.activationCompleted(activationState) }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        guard session.isReachable else { return }
        DispatchQueue.main.async { self.send(.reachable) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        deliver(applicationContext)
    }

    /// L'état envoyé pour la complication.
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        deliver(userInfo)
    }

    nonisolated func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?) {
        guard let error else { return }
        Self.logger.error("File non remise à l'iPhone: \(error.localizedDescription, privacy: .public)")
    }
}
