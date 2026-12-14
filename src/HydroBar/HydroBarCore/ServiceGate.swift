//
//  ServiceGate.swift
//  HydroBar
//
//  HealthKit et WeatherKit demandent un entitlement : dans un build non
//  signé (CI, simulateur), aucun appel n'est tenté. L'Info.plist iPhone porte
//  `HBHealthKitEnabled` et `HBWeatherKitEnabled` = `$(CODE_SIGNING_ALLOWED)`,
//  comme `HBCloudKitEnabled` (AppSync.gate). Jamais pendant les tests.
//

import Foundation

enum ServiceGate {
    static func isEnabled(flag: Any?, environment: [String: String]) -> Bool {
        (flag as? String) == "YES" && environment["XCTestConfigurationFilePath"] == nil
    }
}
