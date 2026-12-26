//
//  LiveWaterRing.swift
//  HydroBariOS
//
//  L'anneau d'eau vivant de l'écran Aujourd'hui.
//

import SwiftUI

/// L'anneau vivant de l'écran Aujourd'hui : il anime ThemedWaterRing (Verre ou
/// Feutrine) avec le gyroscope (ressort de SloshPhysics), les secousses (vagues
/// plus hautes), les chocs contre le bord, la vibration de l'eau sous la main,
/// l'ondulation et la montée à l'ouverture. Avec « Réduire les animations », l'eau est plate et le
/// niveau change sans transition.
///
/// Toute l'animation vit ici ; ThemedWaterRing ne fait qu'afficher un état
/// (et pourra être remplacée par un rendu Rive sans toucher à ce fichier).
/// La TimelineView ne produit des images que si l'eau bouge ou s'il y a des
/// bulles : au repos, plus aucun calcul par image.
struct LiveWaterRing: View {
    @ObservedObject var manager: HydrationManager
    let isGoalReached: Bool
    let bubbles: Bool
    /// Faux quand une feuille couvre l'écran Aujourd'hui (onDisappear ne
    /// vient pas dans ce cas) : gyroscope coupé, plus aucune image calculée.
    let isActive: Bool
    @StateObject private var tilt = MotionTilt(use: .ring)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var slosh = SloshState.rest
    @State private var phase = 0.0
    @State private var lastTick: Date?
    @State private var shownProgress = 0.0
    /// Du niveau de départ à la cible : borne le pourcentage affiché, que le
    /// ressort ferait sinon dépasser (« 103 % »).
    @State private var percentBounds: ClosedRange<Double> = 0...0
    /// Faux jusqu'à la première apparition : l'arc part de 0 et le repère
    /// d'allure glisse depuis le haut jusqu'à sa place.
    @State private var hasOpened = false
    /// Vagues soulevées par les secousses (spec Sensations § 3.3).
    @State private var energy = LiveWaterRing.initialEnergy
    /// Décisions de la texture et des chocs sous la main.
    @State private var waterHaptics = WaterHaptics()

    init(manager: HydrationManager, isGoalReached: Bool, bubbles: Bool, isActive: Bool) {
        self.manager = manager
        self.isGoalReached = isGoalReached
        self.bubbles = bubbles
        self.isActive = isActive
    }

    private var progress: Double {
        #if DEBUG
        if let forced = Self.debugProgress { return forced }
        #endif
        return manager.targetMl > 0 ? manager.currentMl / manager.targetMl : 0
    }

    private var showsGoal: Bool {
        #if DEBUG
        if let forced = Self.debugProgress { return GoalReach.isReached(ratio: forced) }
        #endif
        return isGoalReached
    }

    #if DEBUG
    /// `-HBRing <0…2>` : une progression imposée à l'anneau seul (captures de recette).
    private static let debugProgress = UserDefaults.standard.object(forKey: "HBRing") == nil ? nil : UserDefaults.standard.double(forKey: "HBRing")
    #endif

    private var showsBubbles: Bool { bubbles && !reduceMotion }

    private var isPaused: Bool {
        reduceMotion || scenePhase != .active || !isActive
            || (SloshPhysics.isSettled(slosh, target: tilt.target, energy: energy)
                && !tilt.hasPendingShake && !showsBubbles)
    }

    private var state: WaterRingState {
        WaterRingState(progress: shownProgress,
                       paceFraction: manager.expectedProgress.map { hasOpened ? $0 : 0 },
                       tiltRadians: reduceMotion ? 0 : slosh.angle,
                       wavePhase: phase,
                       isGoalReached: showsGoal,
                       bubbles: showsBubbles,
                       waveAmplitudeScale: reduceMotion ? 1 : energy.amplitudeScale)
    }

    var body: some View {
        TimelineView(.animation(paused: isPaused)) { context in
            // Sans texte imposé : le pourcentage se lit sur la progression
            // interpolée, il compte avec l'eau (ouverture, prises).
            ThemedWaterRing(state: state,
                            accessibilityLabel: manager.progressAccessibilitySummary,
                            percentBounds: percentBounds)
                // L'état avance après chaque image, jamais pendant le calcul de body.
                .onChange(of: context.date) { _, date in advance(to: date) }
        }
        .onAppear {
            open()
            updateTilt()
        }
        .onDisappear {
            tilt.stop()
            if waterHaptics.reset() { HapticsService.shared.stopWater() }
        }
        .onChange(of: scenePhase) { updateTilt() }
        .onChange(of: isActive) { updateTilt() }
        .onChange(of: reduceMotion) {
            if reduceMotion {
                slosh = .rest
                energy = WaveEnergy()
            }
            updateTilt()
        }
        .onChange(of: progress) { _, newValue in
            percentBounds = Self.bounds(from: shownProgress, to: newValue)
            withAnimation(reduceMotion ? nil : Brand.springy) { shownProgress = newValue }
        }
        // Après une pause, la première image repart d'un pas nul ; la
        // vibration de l'eau se tait.
        .onChange(of: isPaused) {
            guard isPaused else { return }
            lastTick = nil
            if waterHaptics.reset() { HapticsService.shared.stopWater() }
        }
    }

    /// Borne le pourcentage du seul côté de l'arrivée : il ne dépasse pas la
    /// cible dans le sens du trajet. L'autre côté reste ouvert : si une
    /// nouvelle cible arrive pendant le ressort, la valeur affichée (que cette
    /// vue ne connaît pas) n'est pas ramenée d'un coup à l'ancienne cible.
    private static func bounds(from start: Double, to target: Double) -> ClosedRange<Double> {
        target >= start ? -.infinity...target : target...Double.infinity
    }

    private func open() {
        guard !hasOpened else { return }
        percentBounds = Self.bounds(from: shownProgress, to: progress)
        withAnimation(reduceMotion ? nil : Brand.uiCurve(1.0)) {
            hasOpened = true
            shownProgress = progress
        }
    }

    private func advance(to date: Date) {
        guard !isPaused else { return }
        let dt = lastTick.map { min(max(date.timeIntervalSince($0), 0), SloshPhysics.maxStep) } ?? 0
        lastTick = date
        guard dt > 0 else { return }
        let shake = tilt.consumeShake()
        energy.add(shake.energy)
        energy.decay(dt: dt)
        let step = SloshPhysics.advance(slosh, target: tilt.target, impulse: shake.impulse, dt: dt)
        slosh = step.state
        phase += dt * waveRate
        HapticsService.shared.apply(waterHaptics.update(energy: energy.value, impact: step.impact,
                                                        now: date.timeIntervalSinceReferenceDate))
    }

    /// Vitesse de l'ondulation, en rad/s (spec Sensations § 3.3) : celle
    /// du Core, ou l'allure active pendant les bulles, plus l'énergie.
    private var waveRate: Double {
        if showsBubbles { return SloshPhysics.activeWaveRate + SloshPhysics.energyWaveRate * energy.value }
        return SloshPhysics.waveRate(velocity: slosh.velocity, energy: energy.value)
    }

    /// Le gyroscope ne tourne que l'app active, l'écran découvert et sans
    /// « Réduire les animations ».
    private func updateTilt() {
        if isActive && scenePhase == .active && !reduceMotion { tilt.start() } else { tilt.stop() }
    }

    /// `-HBWaveEnergy <0…1>` : l'eau démarre agitée (captures de recette).
    private static var initialEnergy: WaveEnergy {
        var energy = WaveEnergy()
        #if DEBUG
        if UserDefaults.standard.object(forKey: "HBWaveEnergy") != nil {
            energy.add(UserDefaults.standard.double(forKey: "HBWaveEnergy"))
        }
        #endif
        return energy
    }
}
