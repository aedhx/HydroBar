//
//  DashboardQueryBar.swift
//  HydroBar
//
//  La barre de requête du tableau de bord (spec § 4.1) : contrôle segmenté
//  de période, menu Filtres (boissons, jours de la semaine), pastilles des
//  filtres actifs et « Tout afficher ». Un contrôle segmenté, pas un geste :
//  sur iPhone, le glissement horizontal reste au pager.
//

import SwiftUI

struct DashboardQueryBar: View {
    @Binding var query: DashboardQuery
    /// Boissons du menu, déjà résolues (archivées et inconnues comprises).
    let drinks: [DrinkKind]
    let drinkName: (DrinkKind) -> String

    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            HStack(spacing: Theme.Spacing.title) {
                periodPicker
                filtersMenu
            }
            if query.isFiltered {
                activeFilters
            }
        }
    }

    // MARK: Période

    private var periodPicker: some View {
        Picker(selection: $query.period) {
            ForEach(DashboardPeriod.allCases) { period in
                Text(verbatim: DashboardText.shortLabel(period))
                    .accessibilityLabel(Text(verbatim: DashboardText.longLabel(period)))
                    .tag(period)
            }
        } label: {
            Text("Period", comment: "VoiceOver label of the dashboard period control")
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        #if os(iOS)
        .gatedSensoryFeedback(.selection, trigger: query.period)
        #endif
        #if os(macOS)
        .controlSize(.small)
        #else
        // Glisser le pouce sur le contrôle déplaçait la sélection (le pager
        // ne reçoit pas un glissement commencé sur un UIControl) : la période
        // changeait sans le vouloir. Ce geste prioritaire absorbe le
        // glissement ; un tap choisit toujours un segment.
        .highPriorityGesture(DragGesture(minimumDistance: 12))
        #endif
    }

    // MARK: Filtres

    private var filtersMenu: some View {
        Menu {
            Section(String(localized: "Drinks", comment: "Settings section and statistics card: drink types")) {
                Toggle(isOn: Binding(get: { !query.hasDrinkFilter },
                                     set: { _ in query = query.withAllDrinks() })) {
                    Label(String(localized: "All Drinks", comment: "Dashboard filter: no drink filter"),
                          systemImage: "square.grid.2x2")
                }
                ForEach(drinks) { drink in
                    Toggle(isOn: Binding(get: { query.drinkIDs.contains(drink.id) },
                                         set: { _ in query = query.togglingDrink(drink.id) })) {
                        // DrinkBadge ne se dessine pas dans un menu système :
                        // le symbole de la boisson le remplace.
                        Label(drinkName(drink), systemImage: drink.symbol)
                    }
                }
            }
            Section(String(localized: "Days of the Week", comment: "Dashboard filter section: days of the week")) {
                weekdayPreset(String(localized: "All Days", comment: "Dashboard filter: no day filter"), days: [])
                weekdayPreset(DashboardText.workdaysLabel, days: DashboardQuery.workdays)
                weekdayPreset(DashboardText.weekendLabel, days: DashboardQuery.weekend)
                Divider()
                ForEach(DashboardText.orderedWeekdays(calendar), id: \.self) { weekday in
                    Toggle(calendar.weekdaySymbols[weekday - 1],
                           isOn: Binding(get: { query.includesWeekday(weekday) },
                                         set: { _ in query = query.togglingWeekday(weekday) }))
                }
            }
        } label: {
            Label(String(localized: "Filters", comment: "Dashboard filter menu button"),
                  systemImage: query.isFiltered
                      ? "line.3.horizontal.decrease.circle.fill"
                      : "line.3.horizontal.decrease.circle")
                .labelStyle(.iconOnly)
                #if os(iOS)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(query.isFiltered ? Brand.waterLight : Brand.labelOnDark)
                .frame(width: 44, height: 44)
                .background { PieceFill(Circle(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
                .overlay { GlassRim(Circle(), Brand.glassControlRim) }
                .contentShape(Circle())
                #else
                .font(Theme.Font.control)
                .foregroundStyle(query.isFiltered ? ThemedColor(Theme.water, \.accent) : ThemedColor(.secondary, \.ink2))
                #endif
        }
        #if os(iOS)
        // Plusieurs coches d'affilée sans rouvrir le menu (indisponible sur Mac,
        // où le menu se ferme à chaque coche).
        .menuActionDismissBehavior(.disabled)
        #else
        // Comme le sélecteur de boisson (DrinkChipRow) : le libellé seul.
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .popoverFocusRing()
        #endif
        .accessibilityValue(Text(verbatim: chips.joined(separator: ", ")))
    }

    private func weekdayPreset(_ title: String, days: Set<Int>) -> some View {
        Toggle(title, isOn: Binding(get: { query.weekdays == days },
                                    set: { _ in query = query.withWeekdays(days) }))
    }

    // MARK: Pastilles

    private var chips: [String] {
        let names = drinks.filter { query.drinkIDs.contains($0.id) }.map(drinkName)
        return [DashboardText.drinkSummary(names: names),
                DashboardText.weekdaySummary(query.weekdays, calendar: calendar)].compactMap { $0 }
    }

    private var activeFilters: some View {
        ChipFlowLayout(spacing: 6) {
            ForEach(chips, id: \.self) { chip in
                Text(verbatim: chip)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    #if os(iOS)
                    .font(StatsFont.footnoteEmphasis)
                    .foregroundStyle(Brand.labelOnDark)
                    .background { PieceFill(Capsule(), Brand.pillFill, felt: FeltFill(.capsule, \.skyControl, lift: .badge)) }
                    #else
                    .font(Theme.Font.footnoteEmphasis)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                    #endif
            }
            Button(String(localized: "Show All", comment: "Dashboard: remove every filter")) {
                query = query.withoutFilters
            }
            .buttonStyle(.borderless)
            #if os(iOS)
            .font(StatsFont.footnoteEmphasis)
            .tint(Brand.linkOnSky)
            .frame(minHeight: 44)
            #else
            .font(Theme.Font.footnoteEmphasis)
            .popoverFocusRing()
            #endif
        }
    }
}
