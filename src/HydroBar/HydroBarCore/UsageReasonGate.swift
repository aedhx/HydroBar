//
//  UsageReasonGate.swift
//  HydroBar
//
//  Raison d'utilisation « médical » (`UsageReason.medical`, clé `usageReason`
//  de `UsageReasonStore`). Lue de façon défensive : la clé peut manquer ou
//  avoir un autre type.
//

import Foundation

enum UsageReasonGate {
    static let key = UsageReasonStore.reasonKey
    static let medical = UsageReason.medical.rawValue

    static func isMedical(defaults: UserDefaults) -> Bool {
        (defaults.object(forKey: key) as? String) == medical
    }
}
