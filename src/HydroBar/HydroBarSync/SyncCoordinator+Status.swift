//
//  SyncCoordinator+Status.swift
//  HydroBar
//
//  Ce que l'app dit de la synchro, et quand elle peut le dater : « À jour »
//  demande une récupération et un envoi dont on sait qu'ils ont réussi.
//

import CloudKit

extension SyncCoordinator {
    func note(_ error: Error) {
        switch (error as? CKError)?.code {
        case .networkUnavailable?, .networkFailure?, .serviceUnavailable?, .requestRateLimited?,
             .zoneBusy?, .operationCancelled?, .serverResponseLost?:
            // Un nouvel essai suivra ; l'état reste celui de la dernière synchro.
            setState(idleState(lastSync: store.lastSync))
        case .quotaExceeded?:
            hitQuota()
        case .notAuthenticated?:
            stopEngine()
            setState(.noAccount)
        case .accountTemporarilyUnavailable?:
            // Compte à revérifier dans Réglages : le moteur réessaie seul
            // quand il redevient disponible. Ce n'est pas une erreur de l'app.
            setState(.noAccount)
        default:
            setState(.error)
        }
    }

    func fetchSucceeded() {
        fetchFailure = nil
        fetchIsProven = true
    }

    func zoneFetchDidFail(_ code: CKError.Code) {
        // Zone pas encore créée : rien à recevoir, ce n'est pas un échec.
        guard code != .zoneNotFound, code != .userDeletedZone else { return }
        zoneFetchFailures += 1
        fetchIsProven = false
        engineIsFetching = false
        fetchFailure = code
        note(CKError(code))
    }

    /// Fin d'une récupération, réussie ou non : le moteur ne le dit pas ici.
    func engineDidFetch() {
        let wasEngineFetch = engineIsFetching
        engineIsFetching = false
        guard callsInFlight == 0 else { return }
        // Première synchro, ou relecture, restée en plan (hors ligne) : la
        // finir, par notre propre récupération. Le journal n'est pas encore parti, pas
        // « À jour » d'ici là.
        if wasEngineFetch, !store.firstSyncDone || isRereadDue { return finishFirstSync() }
        if fetchIsProven { flushWaiting() }
        settle()
    }

    /// Fin d'une récupération ou d'un envoi : « À jour », et daté, seulement
    /// si l'on sait que tout a réussi. Sinon, la date reste celle d'avant.
    func settle() {
        guard driver.isRunning, callsInFlight == 0 else { return }
        if let failure = fetchFailure ?? sendFailure { return note(CKError(failure)) }
        let allSent = store.firstSyncDone && !isRereadDue && resending.isEmpty && !store.hasPendingRecords && !hasRefusals
        if fetchIsProven, allSent { store.lastSync = now() }
        setState(idleState(lastSync: store.lastSync))
    }

    /// Au repos : « À jour », sauf si iCloud refuse la zone ou des fiches, ou
    /// si rien n'a jamais été synchronisé.
    func idleState(lastSync: Date?) -> SyncState {
        guard let lastSync, !hasRefusals else { return .error }
        return .upToDate(lastSync: lastSync)
    }

    /// Repère « tout renvoyer » compris : une liste a débordé.
    private var hasRefusals: Bool { store.hasRefusals || store.hasPendingOverflow }

    func fetchThenFlushPending() async {
        guard driver.isRunning else { return }
        let generation = runGeneration
        guard await fetch(), generation == runGeneration else { return }
        flushWaiting()
        settle()
    }

    /// Après une récupération réussie, les fiches qui l'attendaient partent.
    func flushWaiting() {
        guard driver.isRunning, store.hasPendingRecords else { return }
        requeue(store.takePendingRecordNames().map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) })
    }
}
