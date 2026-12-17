//
//  StatisticsView.swift
//  HydroBar
//
//  Created by Antoine DX on 13/01/2026.
//
//  Le tableau de bord (sous-projet 3) : barre de requête, chiffres clés,
//  Volume, Calendrier, heures et boissons sur la période ; puis, sous
//  « Toujours », le bilan du mois et la série, hors période et hors filtres.
//

import SwiftUI
import Combine
#if os(macOS)
import AppKit
#endif

#if os(macOS)
// MARK: - StatisticsScrollView (Mac)

/// Les statistiques dans leur zone défilante, avec la marge du popover.
///
/// Quand les barres de défilement sont toujours visibles (réglage système, ou
/// souris branchée), la barre prend une quinzaine de points à droite du contenu
/// au lieu de flotter par-dessus : la marge de droite faisait 35 pt, celle de
/// gauche 20. La marge de droite est donc réduite de ce que la barre occupe.
/// La barre vit dans la marge, jamais sur le contenu, et les blocs restent à
/// égale distance des deux bords du popover dans les deux cas.
///
/// Le détail d'un jour s'ouvre ici, à la place des statistiques (spec § 6) :
/// la navigation est interne, `ViewType` ne change pas.
struct StatisticsScrollView: View {
    @ObservedObject var manager: HydrationManager

    @State private var openedDay: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Largeur de la zone défilante, et largeur qu'elle laisse à son contenu.
    @State private var viewportWidth: CGFloat = 0
    @State private var contentWidth: CGFloat = 0

    /// Ce que la barre de défilement retire au contenu : 0 quand elle flotte.
    private var scrollerGutter: CGFloat {
        guard viewportWidth > 0, contentWidth > 0 else {
            // Avant la première mesure, ce qu'AppKit annonce : la marge est
            // juste dès la première image.
            return NSScroller.preferredScrollerStyle == .legacy
                ? NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
                : 0
        }
        return max(viewportWidth - contentWidth, 0)
    }

    var body: some View {
        ScrollView {
            Group {
                if let day = openedDay {
                    DayDetailView(manager: manager, day: day) { open(nil) }
                } else {
                    StatisticsView(manager: manager) { open($0) }
                }
            }
            .padding(.leading, Theme.Spacing.inset)
            .padding(.trailing, max(Theme.Spacing.inset - scrollerGutter, 0))
            .padding(.vertical, Theme.Spacing.inset)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { contentWidth = $0 }
        }
        // Changer de page repart du haut.
        .id(openedDay)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { viewportWidth = $0 }
    }

    private func open(_ day: Date?) {
        withAnimation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion)) {
            openedDay = day
        }
    }
}
#endif

// MARK: - StatisticsView

/// Le contenu du tableau de bord, sans marge : c'est le conteneur (popover
/// Mac, page iPhone) qui la pose, une fois, pour tous les blocs.
struct StatisticsView: View {
    @ObservedObject var manager: HydrationManager
    /// Ouvre le détail d'un jour : page du popover sur Mac, feuille sur iPhone.
    let onOpenDay: (Date) -> Void

    @State private var query = StatisticsView.initialQuery
    /// Calculé hors du `body` (spec § 3.3) ; `nil` avant la première apparition.
    @State private var snapshot: DashboardSnapshot?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Identifiants de défilement (captures de recette, Task 6).
    static let calendarAnchor = "calendar"
    static let alwaysAnchor = "always"

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.section) {
            DashboardQueryBar(query: $query, drinks: filterDrinks, drinkName: DrinkCatalog.displayName)

            if let snapshot {
                if snapshot.isEmpty {
                    emptyState
                } else {
                    cards(snapshot)
                }
            }

            always
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { recompute(with: manager.log) }
        .onChange(of: query) {
            query.save(to: .standard)
            withAnimation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion)) {
                recompute(with: manager.log)
            }
        }
        // `$log` publie avant l'affectation : la valeur reçue est la nouvelle.
        // Pas `journal.changes` : une réception de la synchro n'y passe pas.
        .onReceive(manager.$log.dropFirst()) { recompute(with: $0) }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .receive(on: RunLoop.main)) { _ in
            recompute(with: manager.log)
        }
    }

    // MARK: Calcul

    private static var initialQuery: DashboardQuery {
        #if DEBUG
        // Captures : `-HBDashboard "period=quarter;drinks=coffee,tea;days=weekdays"`.
        if let query = DashboardDebug.query(arguments: ProcessInfo.processInfo.arguments) {
            return query
        }
        #endif
        return DashboardQuery.load(from: .standard)
    }

    private func recompute(with log: IntakeLog) {
        snapshot = Dashboard.snapshot(log: log, query: query, now: Date(), calendar: .current,
                                      defaultGoalMl: manager.defaultTargetMl)
    }

    /// Boissons du menu Filtres : celles qu'on peut choisir, puis les
    /// archivées ou inconnues présentes dans la période ou déjà cochées.
    private var filterDrinks: [DrinkKind] {
        let custom = manager.customDrinks
        return DashboardQuery.filterableDrinkIDs(selectable: manager.selectableDrinks,
                                                 present: snapshot?.presentDrinkIDs ?? [],
                                                 selected: query.drinkIDs)
            .map { DrinkCatalog.resolveShowingUnknown($0, custom: custom) }
    }

    // MARK: Cartes de la période

    /// Les cartes reçoivent des valeurs et se comparent (`.equatable()`) : la
    /// page reste vivante derrière Aujourd'hui sur iPhone, et le manager publie
    /// 20 fois par seconde pendant l'ajout maintenu. Ce `body` se réévalue,
    /// mais SwiftUI saute les cartes tant que leurs données ne changent pas.
    @ViewBuilder
    private func cards(_ snapshot: DashboardSnapshot) -> some View {
        let unit = manager.selectedUnit
        DashboardFigures(snapshot: snapshot, unit: unit)
            .equatable()

        StatsSection(Text("Volume", comment: "Dashboard card title: amount counted per day, week or month")) {
            DashboardVolumeChart(snapshot: snapshot, unit: unit, onOpenDay: onOpenDay)
                .equatable()
        }

        StatsSection(Text("Calendar", comment: "Dashboard card title: one square per day of the period")) {
            DashboardCalendarView(snapshot: snapshot, unit: unit, onOpenDay: onOpenDay)
                .equatable()
        }
        .id(Self.calendarAnchor)

        StatsSection(Text("When You Drink", comment: "Dashboard card title: average intake by hour")) {
            HourlyPatternView(pattern: snapshot.hourly, unit: unit,
                              activeStartHour: manager.activeHoursStart, activeEndHour: manager.activeHoursEnd)
                .equatable()
        }

        // Seulement si une autre boisson que l'eau apparaît.
        if !snapshot.drinks.isEmpty {
            StatsSection(Text("Drinks", comment: "Settings section and statistics card: drink types")) {
                DrinkBreakdownView(slices: snapshot.drinks, unit: unit, customDrinks: manager.customDrinks)
                    .equatable()
            }
        }
    }

    /// Période sans prise, ou filtre qui ne retient rien (spec § 4).
    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.title) {
            StatsEmptyState(systemImage: "calendar",
                            message: Text("Nothing logged for this period", comment: "Dashboard empty state"))
            if query.isFiltered {
                Button(String(localized: "Show All", comment: "Dashboard: remove every filter")) {
                    query = query.withoutFilters
                }
                .buttonStyle(.borderless)
                #if os(iOS)
                .font(StatsFont.calloutEmphasis)
                .tint(Brand.waterLight)
                .frame(minHeight: 44)
                #else
                .font(Theme.Font.calloutEmphasis)
                #endif
            }
        }
    }

    // MARK: Toujours

    /// Le bilan n'existe qu'à partir du premier jour noté du mois. Sans lui,
    /// la section se réduisait à son titre, collé à la section suivante.
    private var hasMonthlyRecap: Bool {
        (manager.monthlySummaries.last?.trackedDays ?? 0) > 0
    }

    /// Hors période et hors filtres, sous un intertitre discret : l'utilisateur
    /// comprend qu'ils ne suivent pas le sélecteur.
    @ViewBuilder
    private var always: some View {
        Text("Always", comment: "Dashboard: heading of the cards that ignore the period and filters")
            #if os(iOS)
            .font(StatsFont.footnoteEmphasis)
            .foregroundStyle(Brand.labelOnDark2)
            #else
            .font(Theme.Font.sectionTitle)
            .foregroundColor(.secondary)
            #endif
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
            .id(Self.alwaysAnchor)

        if hasMonthlyRecap {
            #if os(iOS)
            StatsSection(Text("This Month", comment: "Title for the monthly recap section")) {
                MonthlyRecapView(manager: manager)
            }
            .plain()
            #else
            StatsSection(Text("This Month", comment: "Title for the monthly recap section")) {
                MonthlyRecapView(manager: manager)
            }
            #endif
        }

        StreakCard(streak: manager.currentStreak)
    }
}

// MARK: - Série

/// La carte de la série, inchangée (spec § 7 : à la fusion, la version de
/// `ios-gamification` la remplace, au même endroit).
private struct StreakCard: View {
    let streak: Int
    #if os(macOS)
    @Environment(\.cardStyle) private var cardStyle
    #endif

    var body: some View {
        VStack(spacing: 4) {
            Text(String(localized: "Current streak: \(streak) days 🔥", comment: "Current streak display with number of days"))
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            if streak > 3 {
                Text("You're unstoppable!", comment: "Motivational message for long streaks")
                    #if os(iOS)
                    .font(StatsFont.captionMedium)
                    #else
                    .font(Theme.Font.captionMedium)
                    #endif
                    .foregroundColor(Theme.goal)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, Theme.Spacing.tile)
        #if os(iOS)
        .statCardBackground()
        #else
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.goal.opacity(0.1),
                            Theme.water.opacity(0.05)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .overlay(
            // strokeBorder : le trait reste à l'intérieur du bloc, sur la
            // même ligne que les autres (stroke débordait de 0,75 pt).
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(
                    // Contour : seul un filet ; les autres styles gardent le liseré coloré.
                    cardStyle == .outline
                        ? Color.primary.opacity(0.18)
                        : (streak > 3 ? Theme.goal.opacity(0.3) : Theme.water.opacity(0.2)),
                    lineWidth: cardStyle == .outline ? 1 : 1.5
                )
        )
        #endif
    }
}

#if os(macOS)
#Preview {
    StatisticsScrollView(manager: HydrationManager.shared)
        .frame(width: 320, height: 620)
        .background(Color.black)
}
#endif
