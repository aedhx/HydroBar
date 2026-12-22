//
//  DataPortability.swift
//  HydroBar
//
//  Export et import des données (roadmap F4). Des données qu'on ne peut pas
//  sortir sont des données prises en otage.
//
//  - CSV : un total par jour, pour un tableur.
//  - JSON : le journal complet, prise par prise — une sauvegarde qui se
//    réimporte sans rien compter deux fois.
//

import Foundation

enum DataPortability {

    // MARK: Export

    /// CSV quotidien : `date,amount_ml,target_ml,goal_reached,volume_ml`.
    /// `amount_ml` est la part comptée ; `volume_ml`, le volume bu, vient en
    /// dernier pour ne pas décaler les colonnes des tableurs existants.
    /// Refuse un journal écrit par une version plus récente (il est vide ici).
    ///
    /// Points fixes, pas de séparateur de milliers, dates ISO : le fichier doit
    /// s'ouvrir de la même façon dans un tableur français ou américain, et se
    /// relire par un script.
    static func dailyCSV(from log: IntakeLog, calendar: Calendar, defaultGoal: Double) throws -> String {
        guard !log.isFromNewerVersion else { throw ExportError.newerVersion }
        var lines = ["date,amount_ml,target_ml,goal_reached,volume_ml"]
        let volumes = log.dailyVolumes(calendar: calendar)
        for entry in log.dailyEntries(calendar: calendar, defaultGoal: defaultGoal) {
            let reached = GoalReach.isReached(amountMl: entry.amountMl, goalMl: entry.targetMl)
            lines.append([
                IntakeLog.dayKey(for: entry.date, calendar: calendar),
                number(entry.amountMl),
                number(entry.targetMl),
                reached ? "true" : "false",
                number(volumes[entry.date] ?? entry.amountMl),
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Sauvegarde JSON du journal complet. Refuse un journal écrit par une
    /// version plus récente : il n'est ici qu'un espace réservé, vide.
    static func backupJSON(from log: IntakeLog) throws -> Data {
        guard !log.isFromNewerVersion else { throw ExportError.newerVersion }
        let encoder = IntakeLogStore.encoder
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(log)
    }

    static func suggestedFileName(extension ext: String, date: Date, calendar: Calendar) -> String {
        "HydroBar-\(IntakeLog.dayKey(for: date, calendar: calendar)).\(ext)"
    }

    enum ExportError: Error, Equatable {
        /// Le journal vient d'une version plus récente : l'exporter écrirait un fichier vide.
        case newerVersion
    }

    // MARK: Import

    enum ImportError: Error, Equatable {
        /// Ni une sauvegarde HydroBar, ni un ancien historique.
        case unrecognizedFormat
        /// Contient des quantités négatives, infinies ou démesurées.
        case invalidAmounts
        /// Écrite par une version plus récente de HydroBar.
        case newerVersion
    }

    /// Lit une sauvegarde : le journal (v2 ou v3), ou l'ancien historique
    /// (`historyEntries.json`) pour restaurer une sauvegarde de la v1. Une
    /// sauvegarde d'une version plus récente est refusée.
    static func readBackup(_ data: Data, calendar: Calendar, defaultGoal: Double, now: Date = Date()) throws -> IntakeLog {
        let decoder = IntakeLogStore.decoder
        if let version = IntakeLogStore.storedVersion(of: data), version > IntakeLog.currentVersion {
            throw ImportError.newerVersion
        }
        var log: IntakeLog
        if let current = try? decoder.decode(IntakeLog.self, from: data) {
            log = current
        } else if let legacy = try? decoder.decode([HistoryEntry].self, from: data) {
            log = IntakeLog.migrating(history: legacy, pendingDay: nil, pendingMl: 0,
                                      defaultGoal: defaultGoal, calendar: calendar)
        } else {
            throw ImportError.unrecognizedFormat
        }

        // Sauvegarde d'une version antérieure, sous un autre calendrier.
        _ = log.repairDayKeys(calendar: calendar, now: now)

        // Un fichier importé vient de l'extérieur : mêmes bornes que la saisie.
        // Un événement agrégé représente une journée entière, d'où une borne
        // plus large que pour une prise.
        let valid = log.events.allSatisfy { event in
            let limit = event.isAggregate ? HydrationLimits.goal.upperBound * 2 : HydrationLimits.single.upperBound
            let factorIsValid = event.factor.map { $0.isFinite && DrinkCatalog.factorRange.contains($0) } ?? true
            return event.amountMl.isFinite && event.amountMl > 0 && event.amountMl <= limit && factorIsValid
        }
        guard valid else { throw ImportError.invalidAmounts }
        // Une boisson perso hors des règles de la saisie (nom vide ou trop
        // long, coefficient hors bornes) est écartée ; ses prises gardent
        // leur coefficient figé, déjà vérifié ci-dessus.
        log.removeCustomDrinks { !DrinkCatalog.isAcceptableCustom($0) }
        return log
    }

    // MARK: Formatage

    private static func number(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), value)
    }
}
