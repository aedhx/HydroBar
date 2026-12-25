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
/// la navigation est interne, `ViewType` ne change pas. L'éditeur du déclic
/// aussi (spec Coach § A3) ; en sortir ramène à « Vos habitudes ». Sa saisie
/// est celle du popover : le fermer la garde (`HabitCueEditing`).
struct StatisticsScrollView: View {
    @ObservedObject var manager: HydrationManager
    @Binding var cue: HabitCueEditing
    /// Annulé, enregistré ou retiré.
    let onFinishCue: () -> Void

    @State private var openedDay: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFelt) private var isFelt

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
        ScrollViewReader { proxy in
            ScrollView {
                Group {
                    if let draft = $cue.draft(in: .statistics) {
                        HabitCueEditorMac(manager: manager, draft: draft) { closeEditor(proxy) }
                    } else if let day = openedDay {
                        DayDetailView(manager: manager, day: day) { open(nil) }
                    } else {
                        StatisticsView(manager: manager, onEditCue: edit) { open($0) }
                    }
                }
                .padding(.leading, Theme.Spacing.inset)
                .padding(.trailing, max(Theme.Spacing.inset - scrollerGutter, 0))
                .padding(.vertical, Theme.Spacing.inset)
                .modifier(PopoverCard(gutter: scrollerGutter))
                .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { contentWidth = $0 }
            }
            // Changer de page repart du haut.
            .id(cue.isOpen(in: .statistics) ? AnyHashable(cue.draft?.id) : AnyHashable(openedDay))
            // La carte de feutrine passe sous la barre ; l'en-tête et le bord du popover cachent ce qui défile.
            .scrollClipDisabled(isFelt)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { viewportWidth = $0 }
        }
    }

    private func edit(_ draft: HabitCueDraft) {
        withAnimation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion)) { cue.open(draft, in: .statistics) }
    }

    /// Les statistiques se recalculent en apparaissant : on défile juste après.
    private func closeEditor(_ proxy: ScrollViewProxy) {
        onFinishCue()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(50))
            proxy.scrollTo(StatisticsView.habitsAnchor, anchor: .center)
        }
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
    #if os(macOS)
    /// Ouvre l'éditeur du déclic à la place des statistiques.
    let onEditCue: (HabitCueDraft) -> Void
    #endif
    /// Ouvre le détail d'un jour : page du popover sur Mac, feuille sur iPhone.
    let onOpenDay: (Date) -> Void

    @State private var query = StatisticsView.initialQuery
    /// Calculé hors du `body` (spec § 3.3) ; `nil` avant la première apparition.
    @State private var snapshot: DashboardSnapshot?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Identifiants de défilement (captures de recette, Task 6).
    static let calendarAnchor = "calendar"
    static let alwaysAnchor = "always"
    static let habitsAnchor = "habits"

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

        // Le déclic, hors période et hors filtres, tout près du rythme de la journée.
        if manager.showsHabits {
            #if os(iOS)
            HabitsSection(manager: manager)
                .id(Self.habitsAnchor)
            #else
            HabitsSection(manager: manager, onEdit: onEditCue)
                .id(Self.habitsAnchor)
            #endif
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
        #if os(iOS)
        emptyMessage.modifier(FeltEmptyCard())
        #else
        emptyMessage
        #endif
    }

    private var emptyMessage: some View {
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
                .popoverFocusRing()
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
    /// comprend qu'ils ne suivent pas le sélecteur. L'intertitre n'apparaît
    /// que s'il coiffe au moins une carte (bilan du mois ou série).
    @ViewBuilder
    private var always: some View {
        if hasMonthlyRecap || manager.showStreak {
            Text("Always", comment: "Dashboard: heading of the cards that ignore the period and filters")
                #if os(iOS)
                .font(StatsFont.footnoteEmphasis)
                .foregroundStyle(Brand.labelOnSky2)
                #else
                .font(Theme.Font.sectionTitle)
                .foregroundStyle(Theme.label2)
                #endif
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)
                .id(Self.alwaysAnchor)
        }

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

        // Série calme (jours réguliers) : la carte de ios-gamification, à la
        // place de l'ancienne carte de série.
        if manager.showStreak {
            StatsSection(Text("Streak", comment: "Streak title: section, sheet or KPI label")) {
                StreakKPIs(manager: manager)
            }
        }
    }
}

#if os(macOS)
#Preview {
    StatisticsScrollView(manager: HydrationManager.shared, cue: .constant(HabitCueEditing()), onFinishCue: {})
        .frame(width: 320, height: 620)
        .background(Color.black)
}
#endif
