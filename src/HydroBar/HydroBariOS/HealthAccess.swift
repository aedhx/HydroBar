//
//  HealthAccess.swift
//  HydroBariOS
//
//  Le magasin HealthKit et les autorisations (spec Santé § 3.1, 3.4). Rien
//  n'est tenté dans un build non signé (`HBHealthKitEnabled`), ni sur un
//  appareil sans Santé.
//

import HealthKit
import UIKit

@MainActor
enum HealthAccess {
    static let store = HKHealthStore()
    static let water = HKQuantityType(.dietaryWater)

    static var isAvailable: Bool {
        ServiceGate.isEnabled(flag: Bundle.main.object(forInfoDictionaryKey: "HBHealthKitEnabled"),
                              environment: ProcessInfo.processInfo.environment)
            && HKHealthStore.isHealthDataAvailable()
    }

    /// À l'activation de Santé : écriture de l'eau, lecture des entraînements.
    /// `true` si l'écriture est autorisée.
    static func requestWaterAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [water], read: [HKObjectType.workoutType()])
        } catch {
            return false
        }
        return store.authorizationStatus(for: water) == .sharingAuthorized
    }

    /// Lecture des entraînements (bonus Sport, « Après le sport »). iOS ne dit
    /// jamais si une lecture est refusée : `true` dès que la demande aboutit.
    static func requestWorkoutAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: [HKObjectType.workoutType()])
            return true
        } catch {
            return false
        }
    }

    static func openHealthApp() {
        guard let url = URL(string: "x-apple-health://") else { return }
        UIApplication.shared.open(url)
    }
}
