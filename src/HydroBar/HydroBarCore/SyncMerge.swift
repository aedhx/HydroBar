//
//  SyncMerge.swift
//  HydroBar
//
//  Applique un lot de fiches reçues au journal et aux réglages (spec § 5.2).
//  Les règles sont celles du journal v3 : la suppression gagne (sauf contre
//  une restauration plus récente), l'objectif et la boisson les plus récents
//  gagnent. Le même chemin résout un conflit `serverRecordChanged`.
//

import Foundation

enum SyncMerge {
    /// Un réglage reçu à écrire, avec le tampon de sa fiche.
    struct SettingUpdate: Equatable {
        let key: String
        let json: String
        let modifiedAt: Date
    }

    struct Outcome {
        var log: IntakeLog
        var logChanged = false
        /// Prises apparues ici : elles repoussent le rappel et effacent la
        /// notification affichée (spec § 5.4).
        var addedEvents: [IntakeEvent] = []
        var settings: [SettingUpdate] = []
        /// Même valeur ici et là-bas, mais datée plus tard là-bas : seul le
        /// tampon est à reprendre (`SettingsSyncStore.adoptStamp`), pour que la
        /// prochaine écriture locale passe après. Rien à renvoyer ni à relire.
        var restamped: [SettingUpdate] = []
        /// Fiches dont la version locale gagne : à renvoyer.
        var staleRemote: [SyncRecordRef] = []
        /// Au moins une fiche vient d'une version plus récente de HydroBar.
        var sawNewerSchema = false
        /// Lot de la première synchro de l'appareil (ou d'une réactivation) :
        /// un import en bloc, pas des prises qui viennent d'avoir lieu.
        /// Posé par le coordinateur.
        var isInitialSync = false
    }

    /// - Parameters:
    ///   - settingKeys: les clés synchronisées connues ; les autres sont ignorées.
    ///   - localSetting: JSON et tampon d'un réglage local, `nil` s'il n'a
    ///     jamais été écrit sur cet appareil.
    ///   - keepingCopy: appelé seulement si un total v1 est en double ; le
    ///     double n'est retiré que si le journal est copié.
    ///   - calendar, now: pour lire les clés de jour d'une version antérieure.
    static func apply(_ records: [SyncRecord], to log: IntakeLog, settingKeys: Set<String>,
                      localSetting: (String) -> (json: String, modifiedAt: Date)?,
                      keepingCopy: () -> Bool = { false },
                      calendar: Calendar = .current, now: Date = Date()) -> Outcome {
        var outcome = Outcome(log: log)
        for record in records {
            switch SyncMapper.decode(record) {
            case .intake(let event):
                let result = outcome.log.mergeIntake(id: event.id, incoming: event, deletedAt: nil)
                note(result, ref: .intake(event.id), in: &outcome)
            case .intakeOverTombstone(let event, let deletedAt):
                let result = outcome.log.mergeIntake(id: event.id, incoming: event, deletedAt: deletedAt)
                note(result, ref: .intake(event.id), in: &outcome)
            case .intakeTombstone(let id, let deletedAt):
                let result = outcome.log.mergeIntake(id: id, incoming: nil, deletedAt: deletedAt)
                note(result, ref: .intake(id), in: &outcome)
            case .goal(let dayKey, let goal):
                guard let key = DayKey.repaired(dayKey, calendar: calendar, now: now) else {
                    note(outcome.log.mergeGoal(goal, forKey: dayKey), ref: .goal(dayKey), in: &outcome)
                    continue
                }
                // Fiche d'une version antérieure, sous un autre calendrier. Si
                // son objectif gagne, la fiche au bon nom part avec lui ;
                // l'ancienne reste dans iCloud, sans effet.
                guard outcome.log.mergeGoal(goal, forKey: key) == .tookIncoming else { continue }
                outcome.logChanged = true
                markStale(.goal(key), true, in: &outcome)
            case .drink(let drink):
                note(outcome.log.mergeCustomDrink(drink), ref: .drink(drink.id), in: &outcome)
            case .setting(let key, let received, let modifiedAt):
                guard settingKeys.contains(key) else { continue }
                // Convertie ici, sans réponse : renvoyée, elle éteindrait les
                // congés et le défi d'un appareil resté sur l'ancienne version.
                let json = SyncedSettings.repairingDayKeys(received, forKey: key, calendar: calendar, now: now)
                // Une valeur déjà retenue dans ce lot tient lieu de valeur locale.
                let pending = (outcome.settings + outcome.restamped).last { $0.key == key }
                    .map { (json: $0.json, modifiedAt: $0.modifiedAt) }
                mergeSetting(SettingUpdate(key: key, json: json, modifiedAt: modifiedAt),
                             local: pending ?? localSetting(key), into: &outcome)
            case .newerSchema:
                outcome.sawNewerSchema = true
            case .malformed:
                continue
            }
        }
        dropLegacyDuplicates(in: &outcome, keepingCopy: keepingCopy)
        return outcome
    }

    /// Un total v1 en double est retiré, comme à l'import. Sa pierre tombale
    /// part, y compris s'il est déjà dans iCloud. Sans copie : ni l'un ni l'autre.
    private static func dropLegacyDuplicates(in outcome: inout Outcome, keepingCopy: () -> Bool) {
        let duplicates = outcome.log.collapseLegacyAggregates(keepingCopy: keepingCopy)
        guard !duplicates.isEmpty else { return }
        outcome.logChanged = true
        let ids = Set(duplicates.map(\.id))
        outcome.addedEvents.removeAll { ids.contains($0.id) }
        for event in duplicates { markStale(.intake(event.id), true, in: &outcome) }
    }

    private static func note(_ result: IntakeMergeResult, ref: SyncRecordRef, in outcome: inout Outcome) {
        if result.changed { outcome.logChanged = true }
        if let added = result.added { outcome.addedEvents.append(added) }
        markStale(ref, result.remoteIsStale, in: &outcome)
    }

    private static func note(_ result: MergeOutcome, ref: SyncRecordRef, in outcome: inout Outcome) {
        if result == .tookIncoming { outcome.logChanged = true }
        markStale(ref, result == .keptLocal, in: &outcome)
    }

    /// Une fiche reçue deux fois dans le même lot (deux versions) : c'est la
    /// dernière, celle que garde le serveur, qui dit si la nôtre est à renvoyer.
    private static func markStale(_ ref: SyncRecordRef, _ isStale: Bool, in outcome: inout Outcome) {
        outcome.staleRemote.removeAll { $0 == ref }
        if isStale { outcome.staleRemote.append(ref) }
    }

    /// Le plus récent gagne ; à égalité de tampon, le JSON le plus grand. Une
    /// valeur qui ne correspond pas au type du registre perd toujours : elle
    /// ne s'écrirait pas, et les appareils divergeraient pour de bon. La
    /// valeur locale, s'il y en a une, repart alors pour la remplacer.
    /// Exception, `SyncedSettings.unionKeys` (jalons fêtés) : l'union des deux,
    /// datée du plus récent ; la nôtre repart si l'autre appareil n'a pas tout.
    private static func mergeSetting(_ remote: SettingUpdate, local: (json: String, modifiedAt: Date)?,
                                     into outcome: inout Outcome) {
        let ref = SyncRecordRef.setting(remote.key)
        let isValid = SyncedSettings.isValid(json: remote.json, forKey: remote.key)
        // Jamais écrit ici : la valeur reçue est prise si elle s'écrit, et il
        // n'y a rien à renvoyer.
        guard let local else {
            if isValid { take(remote, into: &outcome) }
            markStale(ref, false, in: &outcome)
            return
        }
        // Même valeur : rien à écrire, mais la date la plus récente se
        // reprend. Oubliée, une réponse donnée ensuite sur une horloge en
        // retard se daterait avant elle, et perdrait. La nôtre, plus
        // récente, repart pour la même raison ; l'autre la reprend sans
        // répondre. L'union, elle, ne regarde pas les dates.
        guard local.json != remote.json else {
            if remote.modifiedAt > local.modifiedAt { restamp(remote, in: &outcome) }
            let ownIsNewer = local.modifiedAt > remote.modifiedAt && !SyncedSettings.unionKeys.contains(remote.key)
            markStale(ref, ownIsNewer, in: &outcome)
            return
        }
        if isValid, let merged = SyncedSettings.union(local.json, remote.json, forKey: remote.key) {
            if merged != local.json {
                take(SettingUpdate(key: remote.key, json: merged, modifiedAt: max(local.modifiedAt, remote.modifiedAt)),
                     into: &outcome)
            }
            markStale(ref, merged != remote.json, in: &outcome)
            return
        }
        let remoteWins = isValid && (remote.modifiedAt != local.modifiedAt
            ? remote.modifiedAt > local.modifiedAt
            : remote.json > local.json)
        if remoteWins { take(remote, into: &outcome) }
        markStale(ref, !remoteWins, in: &outcome)
    }

    /// Une seule mise à jour par clé : la dernière retenue remplace la précédente.
    private static func take(_ update: SettingUpdate, into outcome: inout Outcome) {
        outcome.settings.removeAll { $0.key == update.key }
        outcome.restamped.removeAll { $0.key == update.key }
        outcome.settings.append(update)
    }

    /// La valeur est déjà ici, ou retenue dans ce lot : seule sa date change.
    private static func restamp(_ update: SettingUpdate, in outcome: inout Outcome) {
        if outcome.settings.contains(where: { $0.key == update.key }) { return take(update, into: &outcome) }
        outcome.restamped.removeAll { $0.key == update.key }
        outcome.restamped.append(update)
    }
}

// MARK: - Effets d'une réception (spec § 5.4)

extension SyncMerge.Outcome {
    /// La plus récente des prises reçues : les rappels repartent d'elle, comme
    /// d'une prise locale.
    func latestIntakeDate(notAfter now: Date) -> Date? {
        addedEvents.latestIntakeDate(notAfter: now)
    }

    /// Une prise reçue tombe le jour de `now` : le rappel déjà affiché sur cet
    /// appareil n'a plus lieu d'être.
    func addsIntake(sameDayAs now: Date, calendar: Calendar) -> Bool {
        addedEvents.contains { calendar.isDate($0.date, inSameDayAs: now) }
    }
}
