//
//  SyncControls.swift
//  HydroBar
//
//  Quand l'interrupteur et « Synchroniser maintenant » sont utilisables
//  (spec § 7), identique sur iPhone et Mac.
//

import Foundation

struct SyncControls: Equatable {
    var state: SyncState
    var isEnabled: Bool
    /// `SyncCoordinator.Gate.allowsSync` : build signé, pas coupé de force.
    var gateAllows: Bool

    /// L'interrupteur reste libre tant que la barrière est ouverte : c'est lui
    /// qui rallume la synchro, y compris après `.cloudDataDeleted`.
    var toggleEnabled: Bool { gateAllows }

    /// Rien à relancer quand elle est coupée, déjà en cours, quand une version
    /// plus récente tient les données, ou quand les données iCloud ont été effacées.
    var syncNowEnabled: Bool {
        guard isEnabled, gateAllows else { return false }
        switch state {
        case .syncing, .newerVersionElsewhere, .cloudDataDeleted: return false
        case .disabled, .upToDate, .noAccount, .quotaFull, .accountChanged, .error: return true
        }
    }
}
