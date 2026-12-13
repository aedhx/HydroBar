//
//  TodayView.swift
//  HydroBariOS
//
//  Écran unique, comme le popover Mac (spec § 3, maquette A) : l'anneau en
//  haut, le journal au milieu, les presets et « Maintenir pour ajouter » en
//  bas, sous le pouce. Statistiques et réglages s'ouvrent en feuilles.
//

import SwiftUI

struct TodayView: View {
    @ObservedObject var manager: HydrationManager
    @State private var showsStatistics = false
    @State private var showsSettings = false
    @State private var showsLog = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Branchement provisoire (Task 3) : la Task 4 recompose l'écran.
                    LiveWaterRing(manager: manager,
                                  isGoalReached: manager.targetMl > 0 && manager.currentMl >= manager.targetMl,
                                  bubbles: manager.holdTotalMl > 0,
                                  isActive: true)
                        .frame(width: 260, height: 260)
                        .padding(.top, 8)
                    if manager.dayPlan.enabled {
                        DayKindChip(manager: manager)
                    }
                    if manager.bottleModeEnabled {
                        BottleView(manager: manager)
                    }
                    LogPreview(manager: manager) { showsLog = true }
                    PresetSuggestionBanner(manager: manager)
                }
                .padding(.horizontal, Theme.Spacing.inset)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) {
                AddControls(manager: manager)
                    .padding(.horizontal, Theme.Spacing.inset)
                    .padding(.vertical, 12)
                    .background(.bar)
            }
            .navigationTitle(Text("Today", comment: "Title for today's view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showsStatistics = true } label: {
                        Label(String(localized: "Statistics", comment: "Title for statistics view"),
                              systemImage: "chart.bar.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showsSettings = true } label: {
                        Label(String(localized: "Settings", comment: "Title for settings view"),
                              systemImage: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showsStatistics) { StatisticsSheet(manager: manager) }
            .sheet(isPresented: $showsSettings) { SettingsSheet(manager: manager) }
            .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        }
    }
}

/// Une prise du journal : heure (ou « Plus tôt » pour un total repris de la
/// v1), quantité. Partagée par l'aperçu et la feuille du journal.
struct LogEventRow: View {
    @ObservedObject var manager: HydrationManager
    let event: IntakeEvent

    var body: some View {
        HStack {
            if event.isAggregate {
                Text("Earlier", comment: "Time label for a total imported from the previous version")
                    .foregroundStyle(.secondary)
            } else {
                Text(event.date, style: .time)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(verbatim: "+" + manager.displayValue(for: event.amountMl))
                .monospacedDigit()
        }
        .font(.subheadline)
    }
}

/// Les trois presets puis « Maintenir pour ajouter ».
private struct AddControls: View {
    @ObservedObject var manager: HydrationManager
    /// Incrémenté à chaque appui sur un preset : le retour haptique ne répond
    /// qu'à ce geste, pas aux suppressions ni à « Maintenir pour ajouter ».
    @State private var presetTaps = 0

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ForEach(manager.presetsMl, id: \.self) { preset in
                    Button {
                        manager.addWater(amount: preset)
                        presetTaps += 1
                    } label: {
                        Text(verbatim: manager.displayValue(for: preset))
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .modifier(PresetSurface())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                               manager.displayValue(for: preset)))
                }
            }
            .sensoryFeedback(.success, trigger: presetTaps)
            HoldToAddButton(manager: manager)
        }
    }
}

/// Les trois dernières prises du jour, et l'accès au journal complet.
private struct LogPreview: View {
    @ObservedObject var manager: HydrationManager
    let onShowAll: () -> Void

    var body: some View {
        let events = manager.todayEvents
        VStack(alignment: .leading, spacing: 8) {
            ForEach(events.prefix(3)) { event in
                LogEventRow(manager: manager, event: event)
            }
            Button(action: onShowAll) {
                HStack {
                    Text(String(format: String(localized: "Today's log (%lld)",
                                               comment: "Disclosure title for today's intake list; %lld is the number of entries"),
                                events.count))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .font(.subheadline.weight(.medium))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(.thinMaterial))
    }
}
