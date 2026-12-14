//
//  UsageReasonGate.swift
//  HydroBar
//
//  Raison d'utilisation « médical » (branche ios-onboarding-why, clé
//  `usageReason`, valeur brute "medical"). Lue de façon défensive : la clé
//  peut manquer (avant la fusion) ou avoir un autre type.
//

import Foundation

enum UsageReasonGate {
    static let key = "usageReason"
    static let medical = "medical"

    static func isMedical(defaults: UserDefaults) -> Bool {
        (defaults.object(forKey: key) as? String) == medical
    }
}
