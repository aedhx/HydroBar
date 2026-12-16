//
//  HapticsService.swift
//  HydroBariOS
//
//  Le moteur Core Haptics de l'app (spec Sensations § 4) : un seul, créé à
//  la première vibration, arrêté par le système après deux minutes sans
//  rien jouer. Il lit les deux interrupteurs à chaque demande. Sans moteur
//  haptique (simulateur), il ne fait rien ; `-HBHaptics log` écrit quand
//  même chaque motif dans la console (Debug).
//

import CoreHaptics
import Foundation
import os

@MainActor
final class HapticsService {
    static let shared = HapticsService()

    private let defaults: UserDefaults
    private let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private var engine: CHHapticEngine?
    private var isEngineRunning = false
    /// Numéro de démarrage du moteur, augmenté à chaque (re)démarrage. Les
    /// rappels du moteur le lisent hors du fil principal, d'où le verrou.
    private let engineRun = OSAllocatedUnfairLock(initialState: 0)
    /// La texture de l'eau et le continu de « Maintenir » : des lecteurs en
    /// boucle dont on règle la force en direct.
    private var waterPlayer: CHHapticAdvancedPatternPlayer?
    private var holdPlayer: CHHapticAdvancedPatternPlayer?
    private let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "haptics")
    #if DEBUG
    private let logsPatterns = UserDefaults.standard.string(forKey: "HBHaptics") == "log"
    #endif

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Motifs

    /// Un motif, si « Vibrations » est activé.
    func play(_ pattern: HapticPattern) {
        guard HapticSettings.isEnabled(defaults) else { return }
        start(pattern)
    }

    /// Un motif de l'eau (choc), si « Sentir l'eau » est activé.
    func playWater(_ pattern: HapticPattern) {
        guard HapticSettings.isWaterEnabled(defaults) else { return }
        start(pattern)
    }

    private func start(_ pattern: HapticPattern) {
        log(pattern.name, String(format: "%.2f s", pattern.duration))
        // Un arrêt du moteur peut ne pas être encore signalé : au premier
        // échec, on le marque arrêté et on réessaie une fois.
        for attempt in 0..<2 {
            guard let engine = startedEngine() else { return }
            do {
                let player = try engine.makePlayer(with: pattern.coreHapticsPattern())
                try player.start(atTime: CHHapticTimeImmediate)
                return
            } catch {
                isEngineRunning = false
                if attempt == 1 {
                    logger.error("Motif \(pattern.name, privacy: .public) non joué : \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    // MARK: - L'eau dans la main

    func apply(_ output: WaterHaptics.Output) {
        if let knock = output.knock { playWater(knock) }
        switch output.texture {
        case .none:
            break
        case let .start(intensity, sharpness):
            guard HapticSettings.isWaterEnabled(defaults) else { return }
            log("waterTexture", "start \(intensity)")
            startLoop(\.waterPlayer)
            send(waterPlayer, intensity: intensity, sharpness: sharpness)
        case let .update(intensity, sharpness):
            guard HapticSettings.isWaterEnabled(defaults) else { return stopWater() }
            // Lecteur perdu (arrêt du moteur, serveur réinitialisé) : une
            // seule tentative de recréation par mise à jour, sans bruit.
            if waterPlayer == nil { startLoop(\.waterPlayer) }
            send(waterPlayer, intensity: intensity, sharpness: sharpness)
        case .stop:
            stopWater()
        }
    }

    func stopWater() {
        log("waterTexture", "stop")
        guard waterPlayer != nil else { return }
        try? waterPlayer?.stop(atTime: CHHapticTimeImmediate)
    }

    // MARK: - « Maintenir pour ajouter »

    func startHold(intensity: Double) {
        guard HapticSettings.isEnabled(defaults) else { return }
        log("hold", "start")
        startLoop(\.holdPlayer)
        send(holdPlayer, intensity: intensity, sharpness: 0.3)
    }

    func updateHold(intensity: Double) {
        guard HapticSettings.isEnabled(defaults) else { return }
        // Lecteur perdu : une seule tentative de recréation par mise à jour.
        if holdPlayer == nil { startLoop(\.holdPlayer) }
        send(holdPlayer, intensity: intensity, sharpness: 0.3)
    }

    func stopHold() {
        guard holdPlayer != nil else { return }
        log("hold", "stop")
        try? holdPlayer?.stop(atTime: CHHapticTimeImmediate)
    }

    /// L'app quitte le premier plan, ou un interrupteur se coupe.
    func stopContinuous() {
        stopWater()
        stopHold()
    }

    // MARK: - Moteur

    /// Un continu d'une seconde en boucle, force et netteté pleines : les
    /// paramètres dynamiques le règlent ensuite.
    /// Le lecteur est relu après le démarrage du moteur, qui oublie ceux d'une
    /// course précédente.
    private func startLoop(_ slot: ReferenceWritableKeyPath<HapticsService, CHHapticAdvancedPatternPlayer?>) {
        guard let engine = startedEngine() else { return }
        let existing = self[keyPath: slot]
        do {
            let player = try existing ?? makeLoopPlayer(engine)
            try player.start(atTime: CHHapticTimeImmediate)
            self[keyPath: slot] = player
        } catch {
            try? existing?.stop(atTime: CHHapticTimeImmediate)
            self[keyPath: slot] = nil
            isEngineRunning = false
            logger.error("Continu non démarré : \(error.localizedDescription, privacy: .public)")
        }
    }

    private func makeLoopPlayer(_ engine: CHHapticEngine) throws -> CHHapticAdvancedPatternPlayer {
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
        ], relativeTime: 0, duration: 1)
        let player = try engine.makeAdvancedPlayer(with: CHHapticPattern(events: [event], parameters: []))
        player.loopEnabled = true
        return player
    }

    /// Force (multiplicateur 0…1) et netteté (décalage autour de 0,5).
    private func send(_ player: CHHapticAdvancedPatternPlayer?, intensity: Double, sharpness: Double) {
        guard let player else { return }
        try? player.sendParameters([
            CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: Float(min(max(intensity, 0), 1)), relativeTime: 0),
            CHHapticDynamicParameter(parameterID: .hapticSharpnessControl, value: Float(min(max(sharpness, 0), 1) - 0.5), relativeTime: 0),
        ], atTime: 0)
    }

    private func startedEngine() -> CHHapticEngine? {
        guard supportsHaptics else { return nil }
        if let engine, isEngineRunning { return engine }
        do {
            let engine = try self.engine ?? makeEngine()
            try engine.start()
            self.engine = engine
            isEngineRunning = true
            // Nouveau démarrage : les rappels d'arrêt déjà émis sont périmés,
            // et les lecteurs de la course précédente aussi.
            engineRun.withLock { $0 += 1 }
            stopPlayers()
            return engine
        } catch {
            logger.error("Moteur haptique indisponible : \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func makeEngine() throws -> CHHapticEngine {
        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = true
        // Les deux rappels arrivent hors du fil principal : ils lisent tout de
        // suite le numéro de démarrage en cours, puis passent sur le fil
        // principal. Si le moteur a redémarré entre-temps, le numéro a changé
        // et l'arrêt, déjà dépassé, est ignoré.
        let run = engineRun
        engine.resetHandler = { @Sendable [weak self] in
            let observed = run.withLock { $0 }
            Task { @MainActor in self?.engineDidStop(run: observed) }
        }
        engine.stoppedHandler = { @Sendable [weak self] _ in
            let observed = run.withLock { $0 }
            Task { @MainActor in self?.engineDidStop(run: observed) }
        }
        return engine
    }

    /// Arrêt (inactivité, appel, erreur du serveur) : les lecteurs sont à
    /// recréer, le moteur redémarre à la prochaine demande. Un arrêt observé
    /// pendant un démarrage précédent, arrivé après un redémarrage, est ignoré.
    private func engineDidStop(run observed: Int) {
        guard observed == engineRun.withLock({ $0 }) else { return }
        isEngineRunning = false
        stopPlayers()
    }

    /// Jamais de lecteur en boucle abandonné : on l'arrête avant de l'oublier.
    private func stopPlayers() {
        try? waterPlayer?.stop(atTime: CHHapticTimeImmediate)
        try? holdPlayer?.stop(atTime: CHHapticTimeImmediate)
        waterPlayer = nil
        holdPlayer = nil
    }

    private func log(_ name: String, _ detail: String) {
        #if DEBUG
        if logsPatterns { print("[haptics] \(name) \(detail)") }
        #endif
    }
}
