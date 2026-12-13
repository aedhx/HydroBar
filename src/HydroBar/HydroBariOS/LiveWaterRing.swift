//
//  LiveWaterRing.swift
//  HydroBariOS
//
//  L'anneau d'eau vivant de l'écran Aujourd'hui.
//

import SwiftUI

/// L'anneau vivant de l'écran Aujourd'hui : il anime WaterRingView avec le
/// gyroscope (ressort de SloshPhysics), l'ondulation et la montée à
/// l'ouverture. Avec « Réduire les animations », l'eau est plate et le
/// niveau change sans transition.
///
/// Toute l'animation vit ici ; WaterRingView ne fait qu'afficher un état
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
    @StateObject private var tilt = MotionTilt()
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

    init(manager: HydrationManager, isGoalReached: Bool, bubbles: Bool, isActive: Bool) {
        self.manager = manager
        self.isGoalReached = isGoalReached
        self.bubbles = bubbles
        self.isActive = isActive
    }

    private var progress: Double {
        manager.targetMl > 0 ? manager.currentMl / manager.targetMl : 0
    }

    private var showsBubbles: Bool { bubbles && !reduceMotion }

    private var isPaused: Bool {
        reduceMotion || scenePhase != .active || !isActive
            || (SloshPhysics.isAtRest(slosh, target: tilt.target) && !showsBubbles)
    }

    private var state: WaterRingState {
        WaterRingState(progress: shownProgress,
                       paceFraction: manager.expectedProgress.map { hasOpened ? $0 : 0 },
                       tiltRadians: reduceMotion ? 0 : slosh.angle,
                       wavePhase: phase,
                       isGoalReached: isGoalReached,
                       bubbles: showsBubbles)
    }

    var body: some View {
        TimelineView(.animation(paused: isPaused)) { context in
            // Sans texte imposé : le pourcentage se lit sur la progression
            // interpolée, il compte avec l'eau (ouverture, prises).
            WaterRingView(state: state,
                          accessibilityLabel: manager.progressAccessibilitySummary,
                          percentBounds: percentBounds)
                // L'état avance après chaque image, jamais pendant le calcul de body.
                .onChange(of: context.date) { _, date in advance(to: date) }
        }
        .onAppear {
            open()
            updateTilt()
        }
        .onDisappear { tilt.stop() }
        .onChange(of: scenePhase) { updateTilt() }
        .onChange(of: isActive) { updateTilt() }
        .onChange(of: reduceMotion) {
            if reduceMotion { slosh = .rest }
            updateTilt()
        }
        .onChange(of: progress) { _, newValue in
            percentBounds = Self.bounds(from: shownProgress, to: newValue)
            withAnimation(reduceMotion ? nil : Brand.springy) { shownProgress = newValue }
        }
        // Après une pause, la première image repart d'un pas nul.
        .onChange(of: isPaused) { if isPaused { lastTick = nil } }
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
        slosh = SloshPhysics.step(slosh, target: tilt.target, dt: dt)
        phase += dt * waveRate
    }

    /// Vitesse de l'ondulation, en rad/s (spec § 5) : 1,2 quand l'eau bouge
    /// ou que des bulles montent, puis elle ralentit vers 0,4 à mesure que
    /// l'eau se pose. La boucle ne tourne pas au repos (voir `isPaused`) :
    /// ce rythme lent est donc celui de la fin du mouvement, et l'onde se
    /// fige sans à-coup quand l'image s'arrête.
    private var waveRate: Double {
        if showsBubbles { return Self.activeWaveRate }
        let agitation = min(abs(slosh.velocity) / Self.calmVelocity, 1)
        return Self.idleWaveRate + (Self.activeWaveRate - Self.idleWaveRate) * agitation
    }

    private static let activeWaveRate = 1.2
    private static let idleWaveRate = 0.4
    /// Vitesse angulaire (rad/s) à partir de laquelle l'eau est pleinement
    /// agitée ; une petite correction de quelques degrés reste en dessous.
    private static let calmVelocity = 0.3

    /// Le gyroscope ne tourne que l'app active, l'écran découvert et sans
    /// « Réduire les animations ».
    private func updateTilt() {
        if isActive && scenePhase == .active && !reduceMotion { tilt.start() } else { tilt.stop() }
    }
}
