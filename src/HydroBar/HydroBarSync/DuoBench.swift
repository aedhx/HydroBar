//
//  DuoBench.swift
//  HydroBar
//
//  Banc d'essai de la barrière « À deux » (docs/BARRIERE_A_DEUX.md) : un
//  bouton par étape, un journal à copier. Absent de Release, fermé sans
//  l'argument de lancement `-HBDuoBench`.
//
//  Il ne connaît ni les prises ni les vraies journées : la seule journée
//  qu'il publie est celle d'aujourd'hui, inventée.
//

#if DEBUG
import CloudKit
import Combine
import UserNotifications

@MainActor
final class DuoBench: ObservableObject {
    enum Step: CaseIterable {
        case account, invite, accept, read, publish, cheers, subscribe, leave, removeGuest

        var title: String {
            switch self {
            case .account: "Voir le compte"
            case .invite: "Créer l'invitation"
            case .accept: "Accepter l'invitation reçue"
            case .read: "Relire l'état"
            case .publish: "Publier un jour factice"
            case .cheers: "Santé\u{202F}!"
            case .subscribe: "Poser l'abonnement"
            case .leave: "Partir"
            case .removeGuest: "Retirer la personne"
            }
        }
    }

    static let shared = DuoBench(transport: CloudDuoTransport.live())
    /// Fixé au lancement : fermer le banc prend effet au lancement suivant.
    static let isOpen = isOpen(arguments: ProcessInfo.processInfo.arguments, defaults: .standard)

    private nonisolated static let openKey = "HBDuoBenchOpen"
    private static let logKey = "HBDuoBenchLog"
    private static let maxLines = 400

    @Published private(set) var lines: [String]
    @Published private(set) var isBusy = false
    /// Collée ou touchée, en attente d'« Accepter ».
    @Published private(set) var received: DuoInvitation?
    @Published private(set) var link: URL?

    private var transport: CloudDuoTransport?
    private let defaults: UserDefaults
    private let account: () async throws -> String
    private let allowNotifications: () async throws -> Bool
    private var known = DuoLink.none

    init(transport: CloudDuoTransport?, defaults: UserDefaults = .standard,
         account: @escaping () async throws -> String = DuoBench.accountMark,
         allowNotifications: @escaping () async throws -> Bool = DuoBench.askForNotifications) {
        self.transport = transport
        self.defaults = defaults
        self.account = account
        self.allowNotifications = allowNotifications
        lines = defaults.stringArray(forKey: Self.logKey) ?? []
        note("—— Banc ouvert : \(Self.device), \(ProcessInfo.processInfo.operatingSystemVersionString)")
        self.transport?.onStatus = { [weak self] in self?.note("Statut reçu : \($0.rawValue), \(Self.meaning(of: $0))") }
    }

    private static func meaning(of status: CKShare.ParticipantAcceptanceStatus) -> String {
        switch status {
        case .unknown: "inconnu"
        case .pending: "à prendre"
        case .accepted: "déjà acceptée"
        case .removed: "retirée"
        @unknown default: "nouveau"
        }
    }

    // MARK: - Ouverture

    /// Un lien touché ou une notification relance l'app sans argument : ouvert
    /// une fois avec lui, le banc le reste jusqu'à « Fermer le banc ».
    nonisolated static func isOpen(arguments: [String], defaults: UserDefaults) -> Bool {
        if arguments.contains("-HBDuoBench") { defaults.set(true, forKey: openKey) }
        return defaults.bool(forKey: openKey)
    }

    func close() {
        note("Banc fermé au prochain lancement")
        defaults.removeObject(forKey: Self.openKey)
        defaults.removeObject(forKey: Self.logKey)
    }

    // MARK: - Journal

    func note(_ text: String) {
        let time = Date().formatted(.verbatim("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits)",
                                              timeZone: .current, calendar: .current))
        lines = (lines + ["\(time)  \(text)"]).suffix(Self.maxLines)
        defaults.set(lines, forKey: Self.logKey)
    }

    func clearLog() {
        lines = []
        defaults.removeObject(forKey: Self.logKey)
    }

    /// Une erreur de CloudKit peut citer une adresse, un lien ou un
    /// identifiant de compte.
    nonisolated static func redacted(_ text: String) -> String {
        [(#"https?://\S+"#, "‹lien›"), (#"\S+@\S+"#, "‹adresse›"), (#"_?[0-9A-Fa-f]{8,}(-[0-9A-Fa-f]{4,})*"#, "‹identifiant›")]
            .reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1, options: .regularExpression) }
    }

    private static func describe(_ error: any Error) -> String {
        guard let error = error as? CKError else { return redacted("\(error)") }
        let wait = error.retryAfterSeconds.map { ", réessayer dans \(Int($0)) s" } ?? ""
        return "CKError \(error.code.rawValue)\(wait) : " + redacted(String(describing: error as NSError)).prefix(600)
    }

    // MARK: - Invitation reçue

    func paste(_ text: String?) {
        let trimmed = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme == "https" else { return note("Rien à coller : le presse-papiers n'a pas de lien") }
        received = .link(url)
        note("Lien collé, à accepter")
    }

    func receive(_ metadata: CKShare.Metadata, cold: Bool) {
        received = .opened(metadata)
        note("Lien touché reçu, app \(cold ? "fermée (à froid)" : "ouverte (à chaud)"), à accepter")
    }

    // MARK: - Étapes

    func run(_ step: Step) async {
        guard !isBusy else { return }
        guard let transport else { return note("iCloud est coupé dans cette app : version non signée, ou « -HBSync off »") }
        isBusy = true
        defer { isBusy = false }
        do {
            note("\(step.title) : \(try await perform(step, on: transport))")
        } catch {
            note("\(step.title) : ÉCHEC, \(Self.describe(error))")
        }
    }

    private struct Refusal: Error, CustomStringConvertible {
        let description: String
    }

    private func perform(_ step: Step, on transport: any DuoTransport) async throws -> String {
        switch step {
        case .account:
            return try await account()
        case .invite:
            link = try await transport.createInvitation(name: Self.name)
            return "prête, « Copier le lien »"
        case .accept:
            guard let received else { throw Refusal(description: "aucun lien collé ni touché") }
            try await transport.accept(received, name: Self.name)
            self.received = nil
            return "acceptée"
        case .read:
            return try await read(transport)
        case .publish:
            let today = DayKey.string(for: Date(), calendar: .current)
            guard let snapshot = try await transport.snapshot() else { throw DuoTransportError.notLinked }
            try await transport.publish(goodDays: [today], removing: [], name: Self.name, linkedAt: snapshot.linkedAt)
            return "\(today) écrit, l'autre ne doit rien entendre"
        case .cheers:
            try await transport.sendCheers()
            return "envoyé"
        case .subscribe:
            let allowed = try await allowNotifications()
            try await transport.subscribeToCheers(title: "Santé\u{202F}!", body: "Le banc d'essai vous dit santé.")
            return "posé, notifications \(allowed ? "autorisées" : "REFUSÉES sur cet appareil")"
        case .leave:
            try await transport.leave()
            return "fait"
        case .removeGuest:
            guard try await transport.snapshot()?.role == .owner else { throw Refusal(description: "seule la personne qui invite peut retirer l'autre") }
            try await transport.leave()
            return "fait, zone supprimée"
        }
    }

    private func read(_ transport: any DuoTransport) async throws -> String {
        let snapshot = try await transport.snapshot()
        known = DuoReducer.link(after: .success(snapshot), known: known, calendar: .current)
        let state = switch DuoReducer.state(of: known, now: Date(), calendar: .current) {
        case .none: "aucun lien"
        case .waiting: "invitation en attente"
        case .together(let duo): "à deux, \(duo.goodDaysThisMonth) bonne journée commune"
        case .ended: "vous n'êtes plus à deux"
        }
        guard let snapshot else { return "pas de zone → \(state)" }
        func person(_ person: DuoSnapshot.Person) -> String {
            "\(person.name ?? "sans prénom"), jours \(person.goodDays.sorted()), santé \(Self.shown(person.cheersAt))\(person.left ? ", PARTI" : "")"
        }
        return """
        je suis \(snapshot.role == .owner ? "la personne qui invite" : "l'invité"), place \(snapshot.guestIn ? "prise" : "libre"), \
        début \(Self.shown(snapshot.linkedAt)) | invite : \(person(snapshot.owner)) | invité : \(person(snapshot.guest)) → \(state)
        """
    }

    private static func shown(_ date: Date?) -> String {
        date?.formatted(date: .numeric, time: .standard) ?? "aucun"
    }

    // MARK: - Appareil

    private static var device: String {
        #if targetEnvironment(simulator)
        "simulateur"
        #elseif os(iOS)
        "iPhone"
        #else
        "Mac"
        #endif
    }

    private static var name: String { "Essai \(device)" }

    /// Les 4 derniers signes, assez pour distinguer deux comptes.
    private static func accountMark() async throws -> String {
        guard let container = ContainerDuoCloud(gate: AppSync.gate)?.container else { return "iCloud coupé" }
        guard try await container.accountStatus() == .available else { return "aucun compte iCloud disponible" }
        return "compte …\(try await container.userRecordID().recordName.suffix(4))"
    }

    private static func askForNotifications() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }
}
#endif
