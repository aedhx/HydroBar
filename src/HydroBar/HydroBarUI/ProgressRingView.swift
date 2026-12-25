//
//  ProgressRingView.swift
//  HydroBar
//
//  Created by Antoine DX on 13/01/2026.
//

#if os(macOS)
import AppKit
import SwiftUI

struct ProgressRingView: View {
    @ObservedObject var manager: HydrationManager
    /// Progression affichée, au-delà de 1 pour le second tour.
    @State private var animatedProgress: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    // Célébration de l'objectif (v2)
    @State private var celebrations = 0
    @State private var burstVisible = false
    @State private var burstExpanded = false
    /// Incrémenté quand l'utilisateur passe en retard : le repère pulse.
    @State private var behindPulses = 0

    /// Taille du popover par défaut. Les réglages montrent le même anneau en
    /// petit (`isMiniature`), sans les légendes ni la célébration de l'objectif.
    var diameter: CGFloat = 180
    var lineWidth: CGFloat = 12
    var isMiniature = false
    /// Thème effectif.
    var theme: RingTheme = .ocean

    private var colors: (water: Color, waterLight: Color, goal: Color, goalLight: Color) {
        Theme.ringColors(theme)
    }

    private var progress: Double {
        guard manager.targetMl > 0 else { return 0 }
        return manager.currentMl / manager.targetMl
    }

    private var isGoalReached: Bool { GoalReach.isReached(ratio: progress) }

    private var percentage: Int {
        ProgressPercent.whole(progress)
    }

    /// Jusqu'à deux tours : au-delà de 200 %, l'anneau reste plein.
    private var displayProgress: Double {
        min(progress, 2.0)
    }

    private var isBehind: Bool { manager.paceDeficitMl != nil }

    var body: some View {
        ZStack {
            if isSewn {
                feltRing
            } else {
                RingArcs(progress: animatedProgress, isGoalReached: isGoalReached, lineWidth: lineWidth, theme: theme)
            }

            // Repère d'allure : « où devrais-je en être à cette heure-ci ? »
            // Sans lui, 15 % à 9 h du matin se lit comme un échec alors que tout va bien.
            if let expected = manager.expectedProgress, !isSewn {
                RingPaceMarker(expected: expected, diameter: diameter, lineWidth: lineWidth,
                               pulses: reduceMotion ? nil : behindPulses)
            }

            if burstVisible { burst }

            // Texte au centre
            VStack(spacing: isMiniature ? 1 : 4) {
                // Objectif atteint : une coche, pas seulement le passage au vert.
                // Bleu et vert sont les deux couleurs les plus confondues en
                // deutéranopie (roadmap F7).
                if isGoalReached {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: isMiniature ? 11 : 16, weight: .semibold))
                        .foregroundStyle(ThemedColor(colors.goal, \.goal))
                        .symbolEffect(.bounce, value: celebrations)
                        .transition(.scale.combined(with: .opacity))
                }

                // Les chiffres roulent au lieu de sauter.
                Text("\(percentage)%")
                    .font(isMiniature ? .system(size: diameter * 0.22, weight: .bold, design: .rounded) : Theme.Font.ringValue)
                    .foregroundStyle(Theme.label)
                    .contentTransition(.numericText(value: Double(percentage)))

                if !isMiniature {
                    Text("\(manager.displayValue(for: manager.currentMl)) / \(manager.displayValue(for: manager.targetMl))")
                        .font(Theme.Font.ringCaption)
                        .foregroundStyle(Theme.label2)
                        .contentTransition(.numericText(value: manager.currentMl))

                    if manager.expectedProgress != nil {
                        paceCaption
                    }
                }
            }
            .animation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion), value: percentage)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(manager.progressAccessibilitySummary)
        // « Réduire les animations » : l'anneau se place sans balayage.
        .onAppear {
            withAnimation(Theme.motion(.easeOut(duration: 0.8), reduceMotion: reduceMotion)) {
                animatedProgress = displayProgress
            }
        }
        .onChange(of: displayProgress) { oldValue, newValue in
            withAnimation(Theme.motion(Theme.Motion.ring, reduceMotion: reduceMotion)) {
                animatedProgress = newValue
            }
            if !GoalReach.isReached(ratio: oldValue), GoalReach.isReached(ratio: newValue), !isMiniature { celebrate() }
        }
        .onChange(of: isBehind) { _, behind in
            if behind { behindPulses += 1 }
        }
    }

    // MARK: - La Feutrine

    /// Les petits anneaux des Réglages gardent le trait du Verre.
    private var isSewn: Bool { isFelt && !isMiniature }

    /// Le rail cousu, le boudin et le bouton d'allure, sur l'emprise exacte du trait du Verre,
    /// qui déborde de la moitié de son épaisseur.
    private var feltRing: some View {
        let size = FeltRingSize(diameter: diameter + lineWidth, thickness: lineWidth), palette = FeltPalette.of(scheme)
        return ZStack {
            FeltRail(size: size)
            // Le ressort dépasse sa cible d'un rien : à 100 %, un second tour ferait un point foncé à midi.
            FeltTube(progress: min(animatedProgress, max(displayProgress, 1)),
                     tones: palette.ringTones(for: theme, isGoalReached: isGoalReached), size: size)
            if let expected = manager.expectedProgress { FeltPaceButton(fraction: expected, size: size) }
        }
        .modifier(FeltGoalPreparation(size: size, theme: theme))
        .frame(width: diameter, height: diameter)
    }

    // MARK: - Objectif atteint

    /// Coche qui rebondit, couronne de gouttes, retour haptique du trackpad.
    /// Une seule fois par franchissement.
    private func celebrate() {
        celebrations += 1
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        guard !reduceMotion else { return }

        burstExpanded = false
        burstVisible = true
        withAnimation(.easeOut(duration: 0.9)) { burstExpanded = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) { burstVisible = false }
    }

    private var burst: some View {
        ZStack {
            ForEach(0..<16, id: \.self) { index in
                let angle = Double(index) / 16 * 2 * .pi
                let radius = (diameter / 2) + (burstExpanded ? 26 : 0)
                Circle()
                    .fill(ThemedColor(colors.goalLight, \.goalLight))
                    .frame(width: index.isMultiple(of: 2) ? 6 : 4, height: index.isMultiple(of: 2) ? 6 : 4)
                    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
                    .opacity(burstExpanded ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Repère d'allure

    private var paceCaption: some View {
        Group {
            if let deficit = manager.paceDeficitMl {
                Text(String(format: String(localized: "%@ behind",
                                           comment: "Pace caption when the user is behind schedule"),
                            manager.displayValue(for: deficit)))
                    .foregroundStyle(ThemedColor(Theme.warning, \.warning))
            } else {
                Text("On track", comment: "Pace caption when the user is on schedule")
                    .foregroundStyle(Theme.label2)
            }
        }
        .font(Theme.Font.ringFootnote)
    }
}

/// La piste et les deux tours de l'anneau, sans état : ce que dessine une progression.
struct RingArcs: View {
    let progress: Double
    let isGoalReached: Bool
    let lineWidth: CGFloat
    var theme: RingTheme = .ocean

    /// En diagonale, comme l'anneau d'eau de l'iPhone. Un dégradé angulaire
    /// se referme sur lui-même : son départ et son arrivée faisaient une couture.
    private func gradient(_ colors: [Color]) -> LinearGradient {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        let colors = Theme.ringColors(theme)
        let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        ZStack {
            Circle()
                .stroke(Theme.track, lineWidth: lineWidth)

            // Premier tour
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(isGoalReached ? gradient([colors.goal, colors.goalLight]) : gradient([colors.water, colors.waterLight]),
                        style: style)
                .rotationEffect(.degrees(-90))

            // Second tour au-delà de 100 %, d'une teinte pleine plus foncée, comme
            // sur iPhone. Avant, l'anneau restait plein : 130 % ressemblait à 100 %.
            if progress > 1 {
                Circle()
                    .trim(from: 0, to: min(progress - 1, 1))
                    .stroke(colors.goal.mix(with: .black, by: 0.2), style: style)
                    .rotationEffect(.degrees(-90))
                    .shadow(color: .black.opacity(0.25), radius: 2)
            }
        }
    }
}

/// Graduation traversant la bande de l'anneau à la position attendue.
/// C'est une **forme** distincte, pas une nuance de couleur : le repère reste
/// lisible en cas de daltonisme, comme en niveaux de gris.
/// En passant en retard, il pulse trois fois puis s'immobilise : l'œil le
/// remarque une fois, sans animation permanente.
struct RingPaceMarker: View {
    /// Où l'on devrait en être, de 0 à 1.
    let expected: Double
    let diameter: CGFloat
    let lineWidth: CGFloat
    /// Passages en retard, chacun fait pulser le repère ; `nil` : immobile
    /// (« Réduire les animations »).
    let pulses: Int?

    var body: some View {
        Capsule()
            .fill(Color.primary.opacity(0.55))
            .frame(width: 3, height: lineWidth + 8)
            .phaseAnimator(pulses == nil ? [false] : [false, true, false, true, false, true, false],
                           trigger: pulses) { marker, phase in
                marker
                    .scaleEffect(x: phase ? 1.6 : 1, y: phase ? 1.25 : 1)
                    .opacity(phase ? 1 : 0.85)
            } animation: { _ in
                .easeInOut(duration: 0.3)
            }
            // Le trait de l'anneau est centré sur le bord du cercle : le repère aussi.
            .offset(y: -diameter / 2)
            .rotationEffect(.degrees(expected * 360))
    }
}

#Preview {
    ProgressRingView(manager: HydrationManager.shared)
        .padding()
}
#endif
