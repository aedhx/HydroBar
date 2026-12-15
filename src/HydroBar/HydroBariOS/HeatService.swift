//
//  HeatService.swift
//  HydroBariOS
//
//  La température maximale du jour (spec Santé § 4.4) : une requête
//  WeatherKit par jour, à la position approximative du moment, lue au
//  moment de la requête et jamais stockée. Seule la température est gardée
//  (HeatCache), et jamais synchronisée. Une erreur supprime le bonus
//  Chaleur du jour, sans message. Debug : `-HBHeat <°C>` remplace la
//  maximale (SanteDebug.heatCelsius), toujours absent en Release.
//

import CoreLocation
import UIKit
import WeatherKit

@MainActor
final class HeatService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = HeatService()

    /// Sans entitlement WeatherKit (build non signé), aucun appel.
    static var isAvailable: Bool {
        ServiceGate.isEnabled(flag: Bundle.main.object(forInfoDictionaryKey: "HBWeatherKitEnabled"),
                              environment: ProcessInfo.processInfo.environment)
    }

    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private let locator = CLLocationManager()
    private var pendingLocation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        locator.delegate = self
        locator.desiredAccuracy = kCLLocationAccuracyReduced
        authorization = locator.authorizationStatus
    }

    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    private var isAuthorized: Bool { authorization == .authorizedWhenInUse || authorization == .authorizedAlways }

    /// Demandée seulement à l'activation de Chaleur, « Quand l'app est active ».
    func requestAuthorization() {
        guard authorization == .notDetermined else { return }
        locator.requestWhenInUseAuthorization()
    }

    /// La maximale du jour en °C : le cache du jour, sinon une requête si la
    /// journée a commencé ; `nil` sans autorisation, sans réseau ou en erreur.
    func todayMaxCelsius(now: Date, window: ActiveWindow) async -> Double? {
        #if DEBUG
        // `-HBHeat <°C>` : ni WeatherKit, ni position, ni cache (rien d'écrit).
        if let simulated = SanteDebug.heatCelsius(arguments: ProcessInfo.processInfo.arguments) { return simulated }
        #endif
        let calendar = Calendar.current
        let raw = UserDefaults.standard.string(forKey: HeatCache.key)
        if let cached = HeatCache.today(raw, now: now, calendar: calendar) { return cached.celsius }
        guard HeatCache.needsFetch(raw, now: now, window: window, calendar: calendar),
              Self.isAvailable, isAuthorized
        else { return nil }
        // Sans position (arrière-plan, pas encore de relevé) : rien n'est
        // mémorisé, un prochain passage au premier plan peut encore essayer.
        guard let location = await currentLocation() else { return nil }
        let celsius = await fetchMaxCelsius(for: location, now: now)
        UserDefaults.standard.set(HeatCache(day: IntakeLog.dayKey(for: now, calendar: calendar), celsius: celsius).encoded(),
                                  forKey: HeatCache.key)
        return celsius
    }

    private func fetchMaxCelsius(for location: CLLocation, now: Date) async -> Double? {
        do {
            let daily = try await WeatherService.shared.weather(for: location, including: .daily)
            let today = daily.forecast.first { Calendar.current.isDate($0.date, inSameDayAs: now) }
            return today?.highTemperature.converted(to: .celsius).value
        } catch {
            return nil
        }
    }

    /// Premier plan : une position fraîche. Arrière-plan : la dernière connue
    /// du système, sans nouvelle demande.
    private func currentLocation() async -> CLLocation? {
        guard UIApplication.shared.applicationState == .active else { return locator.location }
        guard pendingLocation == nil else { return nil }
        return await withCheckedContinuation { continuation in
            pendingLocation = continuation
            locator.requestLocation()
        }
    }

    private func finishLocation(_ location: CLLocation?) {
        pendingLocation?.resume(returning: location)
        pendingLocation = nil
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let location = locations.last
        Task { @MainActor in self.finishLocation(location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finishLocation(nil) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            await GoalBonusCenter.shared.refresh()
        }
    }
}
