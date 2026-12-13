//
//  TodayView.swift
//  HydroBariOS
//
//  L'écran Aujourd'hui dans le monde du site (spec § 4.1, direction A) : le
//  fond d'écran derrière tout, deux boutons ronds en verre et le titre en
//  haut, puis une seule vitre sombre jusqu'en bas. Dans la vitre, l'anneau
//  d'eau, sa légende, le journal en lignes fines ; en bas, à portée du
//  pouce, les presets et « Maintenir pour ajouter ». Statistiques, réglages
//  et journal complet s'ouvrent en feuilles.
//

import SwiftUI

struct TodayView: View {
    /// Feuille à ouvrir au premier affichage : sert à l'argument de lancement
    /// Debug `-HBScreen` (captures de recette), `.none` sinon.
    enum InitialSheet { case none, log, statistics, settings }

    @ObservedObject var manager: HydrationManager
    let initialSheet: InitialSheet
    /// Vrai quand l'accueil (fullScreenCover de RootView) couvre l'écran :
    /// gyroscope coupé et fête retenue, comme sous une feuille.
    let isCovered: Bool
    @State private var showsStatistics = false
    @State private var showsSettings = false
    @State private var showsLog = false
    @State private var didOpenInitialSheet = false
    /// Vrai pendant « Maintenir pour ajouter » : des bulles montent dans l'eau.
    @State private var isHolding = false
    @State private var drops: [DropEffect.Drop] = []
    /// Centre de l'anneau dans l'espace "today", là où tombent les gouttes.
    /// Gardé dans une boîte non observée : il change à chaque image de
    /// défilement, et ne se lit qu'au départ d'une goutte ou d'une gerbe.
    @State private var ringCenter = PointBox()
    /// La fête affichée : elle rattrape `celebrator.burstID` quand plus rien
    /// ne couvre l'écran, pour ne pas jouer cachée derrière une feuille.
    @State private var shownBurstID = 0
    @StateObject private var celebrator = GoalCelebrator()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(manager: HydrationManager, initialSheet: InitialSheet = .none, isCovered: Bool = false) {
        self.manager = manager
        self.initialSheet = initialSheet
        self.isCovered = isCovered
    }

    private var isGoalReached: Bool {
        manager.targetMl > 0 && manager.currentMl >= manager.targetMl
    }

    /// Une feuille ou l'accueil cache l'écran Aujourd'hui.
    private var isHidden: Bool {
        isCovered || showsStatistics || showsSettings || showsLog
    }

    var body: some View {
        VStack(spacing: 14) {
            header
            pane
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .background { WallpaperView().ignoresSafeArea() }
        .overlay { DropEffect(drops: drops) }
        .overlay {
            // La gerbe part du centre de l'anneau.
            CelebrationBurst(trigger: shownBurstID)
                .frame(width: 900, height: 900)
                .position(ringCenter.value)
        }
        .sensoryFeedback(.success, trigger: shownBurstID)
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
        }
        .onChange(of: celebrator.burstID) { playPendingBurst(after: 0) }
        // Après une feuille, on attend la fin de sa descente.
        .onChange(of: isHidden) { playPendingBurst(after: 0.35) }
        .coordinateSpace(.named("today"))
        .sheet(isPresented: $showsStatistics) { StatisticsSheet(manager: manager) }
        .sheet(isPresented: $showsSettings) { SettingsSheet(manager: manager) }
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        .task { openInitialSheet() }
    }

    // MARK: - En haut

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            GlassIconButton(systemImage: "chart.bar.fill",
                            label: String(localized: "Statistics", comment: "Title for statistics view")) {
                showsStatistics = true
            }
            Spacer(minLength: 0)
            VStack(spacing: 1) {
                Text("Today", comment: "Title for today's view")
                    .font(BrandFonts.display(22, relativeTo: .title2))
                    .foregroundStyle(Brand.labelOnDark)
                    .accessibilityAddTraits(.isHeader)
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(2)
            }
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            GlassIconButton(systemImage: "gearshape.fill",
                            label: String(localized: "Settings", comment: "Title for settings view")) {
                showsSettings = true
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: - La vitre

    private var pane: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    ring
                    caption
                    if manager.dayPlan.enabled {
                        DayKindChip(manager: manager)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Brand.glassControl))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                    }
                    if manager.bottleModeEnabled {
                        BottleView(manager: manager)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06)))
                    }
                    TodayLogPreview(manager: manager) { showsLog = true }
                    PresetSuggestionBanner(manager: manager)
                }
                .padding(.horizontal, 20)
                .padding(.top, 22)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            controls
        }
        .frame(maxHeight: .infinity)
        .glassPane(isGoalReached ? .goal : .dark)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: isGoalReached)
        .environment(\.colorScheme, .dark)
    }

    private var ring: some View {
        LiveWaterRing(manager: manager,
                      isGoalReached: isGoalReached,
                      bubbles: isHolding,
                      isActive: !isHidden)
            .aspectRatio(1, contentMode: .fit)
            // 75 % de la largeur ; un peu moins aux tailles d'accessibilité,
            // pour laisser la légende et le journal remonter.
            .containerRelativeFrame(.horizontal) { width, _ in
                width * (dynamicTypeSize.isAccessibilitySize ? 0.6 : 0.75)
            }
            .onGeometryChange(for: CGPoint.self) { proxy in
                let frame = proxy.frame(in: .named("today"))
                return CGPoint(x: frame.midX, y: frame.midY)
            } action: { ringCenter.value = $0 }
            .overlay(alignment: .topTrailing) {
                if isGoalReached { goalBadge }
            }
            .animation(reduceMotion ? nil : Brand.springy, value: isGoalReached)
    }

    /// La pastille ✓ posée en haut à droite de l'anneau à l'objectif atteint.
    private var goalBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Brand.goal))
            .accessibilityHidden(true)
            .transition(.scale.combined(with: .opacity))
    }

    /// Quantité sur objectif et allure, avec les clés et formats de la
    /// légende de ProgressRingView (« %@ / %@ », « On track », « %@ behind »).
    /// Côte à côte, ou l'une sous l'autre si Dynamic Type les élargit.
    private var caption: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                amountCaption
                if manager.expectedProgress != nil {
                    Circle().fill(Brand.labelOnDark2.opacity(0.5)).frame(width: 3, height: 3)
                    paceCaption
                }
            }
            VStack(spacing: 4) {
                amountCaption
                if manager.expectedProgress != nil { paceCaption }
            }
        }
        .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark2)
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .padding(.top, -2)
    }

    private var amountCaption: some View {
        Text("\(manager.displayValue(for: manager.currentMl)) / \(manager.displayValue(for: manager.targetMl))")
            .contentTransition(.numericText(value: manager.currentMl))
    }

    @ViewBuilder
    private var paceCaption: some View {
        if let deficit = manager.paceDeficitMl {
            Text(String(format: String(localized: "%@ behind",
                                       comment: "Pace caption when the user is behind schedule"),
                        manager.displayValue(for: deficit)))
                .foregroundStyle(Theme.warning)
        } else {
            Text("On track", comment: "Pace caption when the user is on schedule")
        }
    }

    // MARK: - En bas, sous le pouce

    private var controls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ForEach(manager.presetsMl, id: \.self) { preset in
                    PresetKey(manager: manager, amountMl: preset) { origin in
                        launchDrop(from: origin)
                    }
                }
            }
            HoldToAddButton(manager: manager) { isHolding = $0 }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
        }
    }

    // MARK: - Actions

    /// Une goutte de la touche vers l'anneau, retirée une fois tombée.
    private func launchDrop(from origin: CGPoint) {
        guard ringCenter.value != .zero else { return }
        let drop = DropEffect.Drop(id: UUID(), from: origin, to: ringCenter.value)
        drops.append(drop)
        DispatchQueue.main.asyncAfter(deadline: .now() + DropEffect.lifetime) {
            drops.removeAll { $0.id == drop.id }
        }
    }

    /// Joue une fois la fête en attente, l'écran découvert. Le jour est déjà
    /// marqué par GoalCelebrator : seul l'affichage (et l'haptique) est
    /// différé, et plusieurs fêtes retenues n'en font qu'une.
    private func playPendingBurst(after delay: TimeInterval) {
        guard !isHidden, shownBurstID != celebrator.burstID else { return }
        guard delay > 0 else {
            shownBurstID = celebrator.burstID
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !isHidden else { return }
            shownBurstID = celebrator.burstID
        }
    }

    private func openInitialSheet() {
        guard !didOpenInitialSheet else { return }
        didOpenInitialSheet = true
        switch initialSheet {
        case .none: break
        case .log: showsLog = true
        case .statistics: showsStatistics = true
        case .settings: showsSettings = true
        }
    }
}

/// Boîte de référence : la modifier n'invalide pas la vue qui la garde.
private final class PointBox {
    var value: CGPoint = .zero
}

/// Une prise du journal : heure (ou « Plus tôt » pour un total repris de la
/// v1) en chiffres tabulaires, quantité. Partagée par l'aperçu et la feuille
/// du journal.
struct LogEventRow: View {
    @ObservedObject var manager: HydrationManager
    let event: IntakeEvent

    var body: some View {
        HStack {
            Group {
                if event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(event.date, style: .time)
                }
            }
            .foregroundStyle(Brand.labelOnDark2)
            Spacer()
            Text(verbatim: "+" + manager.displayValue(for: event.amountMl))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
    }
}

/// Les trois dernières prises du jour en lignes fines (filets blancs à
/// 12 %), puis l'accès au journal complet.
private struct TodayLogPreview: View {
    @ObservedObject var manager: HydrationManager
    let onShowAll: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let events = manager.todayEvents
        VStack(spacing: 0) {
            if events.isEmpty {
                Text("Nothing logged yet today.", comment: "Empty state of today's log")
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                hairline
            }
            ForEach(events.prefix(3)) { event in
                LogEventRow(manager: manager, event: event)
                    .padding(.vertical, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                hairline
            }
            Button(action: onShowAll) {
                HStack {
                    Text(String(format: String(localized: "Today's log (%lld)",
                                               comment: "Disclosure title for today's intake list; %lld is the number of entries"),
                                events.count))
                        .monospacedDigit()
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Brand.labelOnDark2)
                        .accessibilityHidden(true)
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: events.map(\.id))
    }

    private var hairline: some View {
        Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
    }
}
