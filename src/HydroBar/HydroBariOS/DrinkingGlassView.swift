//
//  DrinkingGlassView.swift
//  HydroBariOS
//
//  « Cul sec ! » (spec Sensations § 6) : un verre d'eau plein écran que
//  l'on vide en penchant l'iPhone, clin d'œil aux premières apps de l'App
//  Store. S'ouvre par un appui long sur l'anneau ou depuis les Réglages.
//  Le verre bu ne compte que si l'on touche « Ajouter ».
//

import SwiftUI
import UIKit

struct DrinkingGlassView: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFelt) private var isFelt
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @StateObject private var motion = MotionTilt(use: .glass)
    @State private var glass = DrinkingGlass()
    @State private var slosh = SloshState.rest
    @State private var energy = WaveEnergy()
    @State private var phase = 0.0
    @State private var lastTick: Date?
    @State private var nextGulp = Date.distantPast
    @State private var plate = Plate.offer
    @State private var plateToken = 0

    /// La plaque du verre vide : la proposition, puis « Annuler » un moment.
    private enum Plate: Equatable {
        case offer
        case added(IntakeEvent)
        case done
    }

    var body: some View {
        VStack(spacing: 24) {
            header
            TimelineView(.animation(paused: scenePhase != .active)) { context in
                drawnGlass
                    .onChange(of: context.date) { _, date in advance(to: date) }
            }
            .aspectRatio(0.62, contentMode: .fit)
            .padding(.horizontal, 36)
            .contentShape(Rectangle())
            .onTapGesture { if !canTilt { sip() } }
            .accessibilityElement()
            .accessibilityLabel(glassDescription)
            .accessibilityActions {
                // Pas de gorgée à proposer sur un verre vide.
                if !glass.isEmpty {
                    Button(action: sip) {
                        Text("Take a Sip", comment: "Bottoms Up glass: VoiceOver action that drinks a quarter of the glass")
                    }
                }
            }
            footer
                .frame(minHeight: 120, alignment: .top)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ThemedWallpaper(style: manager.effectiveWallpaper, hasSea: true).ignoresSafeArea() }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 30).onEnded { value in
            if value.translation.height > 120 { dismiss() }
        })
        .onAppear { updateMotion() }
        .onDisappear { motion.stop() }
        .onChange(of: scenePhase) { updateMotion() }
        .themedColorScheme()
    }

    /// Le verre et son eau, selon le thème.
    @ViewBuilder private var drawnGlass: some View {
        let tilt = reduceMotion ? 0 : slosh.angle, swell = reduceMotion ? 1 : energy.amplitudeScale
        let bubbles = !reduceMotion && !glass.isEmpty
        if isFelt {
            FeltGlass(level: glass.level, tilt: tilt, phase: phase, amplitudeScale: swell, bubbles: bubbles)
        } else {
            GlassCanvas(level: glass.level, tilt: tilt, phase: phase, amplitudeScale: swell, bubbles: bubbles)
        }
    }

    // MARK: - Haut et bas

    private var header: some View {
        HStack {
            Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            Spacer(minLength: 0)
            Text("Bottoms Up!", comment: "Hidden glass easter egg (iPhone): Settings row and screen title; drink it all in one go")
                .font(BrandFonts.display(26, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            GlassIconButton(systemImage: "xmark",
                            label: String(localized: "Close", comment: "Button: close the challenge summary")) {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if glass.isEmpty {
            VStack(spacing: 12) {
                plateView
                Button(action: refill) {
                    Text("Refill", comment: "Bottoms Up glass: button that fills the glass again")
                        .font(BrandFonts.text(17, weight: .bold, relativeTo: .headline))
                        .foregroundStyle(Brand.labelOnAction)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background {
                            PieceFill(RoundedRectangle(cornerRadius: 14, style: .continuous), Brand.action,
                                      felt: FeltFill(.key, \.action, lift: .button, stitch: \.actionStitch))
                        }
                }
                .buttonStyle(PressableStyle())
            }
        } else {
            Text(canTilt
                 ? String(localized: "Tilt your iPhone to drink", comment: "Bottoms Up glass: hint")
                 : String(localized: "Tap the glass to take a sip", comment: "Bottoms Up glass: hint without motion sensor"))
                .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnSky2)
                .multilineTextAlignment(.center)
                // Sur un petit iPhone, la consigne descend jusqu'à la mer.
                .modifier(FeltSeaNote())
        }
    }

    @ViewBuilder
    private var plateView: some View {
        switch plate {
        case .offer where !manager.isLogReadOnly:
            capsule(text: String(format: String(localized: "Add %@ to your day?",
                                                comment: "Bottoms Up glass: offer to log the glass; %@ is an amount"),
                                 manager.displayValue(for: DrinkingGlass.volumeMl)),
                    button: String(localized: "Add", comment: "Past drink form: confirm"), action: add)
        case .added(let event):
            capsule(text: String(format: String(localized: "%@ added to your day",
                                                comment: "Bottoms Up glass: plate after logging the glass; %@ is an amount"),
                                 manager.displayValue(for: event.amountMl)),
                    button: String(localized: "Undo"), action: { undo(event) })
        default:
            EmptyView()
        }
    }

    /// Aux plus grandes tailles, la phrase entière sur une plaque, son bouton dessous. Le Verre garde sa capsule.
    @ViewBuilder
    private func capsule(text: String, button: String, action: @escaping () -> Void) -> some View {
        if isFelt, dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 4) {
                Text(verbatim: text)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                plateButton(button, action: action)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .frame(maxWidth: .infinity)
            .cardSurface(.plate)
        } else {
            pill(text: text, button: button, action: action)
        }
    }

    private func plateButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.waterLight)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    /// La capsule de verre d'`AddUndoPlate` : un texte, un bouton.
    private func pill(text: String, button: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 6) {
            Text(verbatim: text)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            plateButton(button, action: action)
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .cardSurface(.pill)
    }

    // MARK: - Boire

    /// Le capteur mesure (ou la bascule de debug) : on boit en penchant ;
    /// sinon, un tap boit une gorgée.
    private var canTilt: Bool {
        #if DEBUG
        if Self.debugLean != nil { return true }
        #endif
        return motion.isLive
    }

    private func updateMotion() {
        if scenePhase == .active { motion.start() } else { motion.stop() }
    }

    private func advance(to date: Date) {
        let dt = lastTick.map { min(max(date.timeIntervalSince($0), 0), SloshPhysics.maxStep) } ?? 0
        lastTick = date
        guard dt > 0 else { return }
        let shake = motion.consumeShake()
        let gravity = motion.gravity
        if !reduceMotion {
            energy.add(shake.energy)
            energy.decay(dt: dt)
            let target = DrinkingGlass.surfaceTarget(gravityX: gravity.x, gravityY: gravity.y)
            slosh = SloshPhysics.advance(slosh, target: target, impulse: shake.impulse, dt: dt,
                                         limit: DrinkingGlass.surfaceLimit).state
            phase += dt * (SloshPhysics.waveRate(velocity: slosh.velocity, energy: energy.value) + (glass.isEmpty ? 0 : 0.6))
        }
        drink(lean: currentLean(gravity), dt: dt, now: date)
    }

    private func currentLean(_ gravity: MotionTilt.Gravity) -> Double {
        #if DEBUG
        if let lean = Self.debugLean { return lean }
        #endif
        guard motion.isLive else { return 0 }
        return DrinkingGlass.lean(gravityY: gravity.y, gravityZ: gravity.z) ?? 0
    }

    private func drink(lean: Double, dt: Double, now: Date) {
        let flow = DrinkingGlass.flow(lean: lean)
        guard flow > 0, !glass.isEmpty else { return }
        if glass.drink(lean: lean, dt: dt) { return finish() }
        guard now >= nextGulp else { return }
        HapticsService.shared.play(HapticPatterns.glassGulp(flow: flow))
        nextGulp = now.addingTimeInterval(HapticPatterns.gulpInterval(flow: flow))
    }

    /// Ce que VoiceOver lit sur le verre : le niveau actuel.
    private var glassDescription: String {
        String(format: String(localized: "Glass of water, %@ full",
                              comment: "Bottoms Up glass: VoiceOver label; %@ is a percentage"),
               ProgressPercent.localized(glass.level))
    }

    private func sip() {
        guard !glass.isEmpty else { return }
        HapticsService.shared.play(HapticPatterns.glassGulp(flow: 1))
        if glass.sip() {
            finish()
        } else {
            // Le libellé ne s'annonce pas tout seul quand il change : on dit
            // le nouveau niveau après la gorgée.
            AccessibilityNotification.Announcement(glassDescription).post()
        }
    }

    private func finish() {
        HapticsService.shared.play(HapticPatterns.glassEmpty)
        plate = .offer
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    private func refill() {
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: DrinkingGlass.volumeMl))
        plateToken += 1
        plate = .offer
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.8)) { glass.refill() }
    }

    // MARK: - Compter le verre

    private func add() {
        guard case .offer = plate else { return }
        guard let event = manager.addDrink(amount: DrinkingGlass.volumeMl, drink: DrinkCatalog.water) else { return }
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
        plate = .added(event)
        plateToken += 1
        let token = plateToken
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if token == plateToken, case .added = plate { plate = .done }
        }
    }

    private func undo(_ event: IntakeEvent) {
        plateToken += 1
        manager.removeEvent(id: event.id)
        HapticsService.shared.play(HapticPatterns.undo)
        plate = .offer
    }

    #if DEBUG
    /// `-HBGlassTilt <degrés>` : une bascule fixe, pour boire au simulateur.
    private static var debugLean: Double? {
        guard UserDefaults.standard.object(forKey: "HBGlassTilt") != nil else { return nil }
        return UserDefaults.standard.double(forKey: "HBGlassTilt") * .pi / 180
    }
    #endif
}
