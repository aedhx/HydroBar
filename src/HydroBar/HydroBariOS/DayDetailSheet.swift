//
//  DayDetailSheet.swift
//  HydroBariOS
//
//  Détail d'un jour du tableau de bord (spec § 5) : date, petit anneau avec
//  le total et l'objectif de l'époque, prises en lignes fines (balayer pour
//  supprimer, plaque « Annuler » du journal), prise oubliée limitée au jour.
//  Fond d'écran du site, vitre profonde, comme le journal du jour.
//

import SwiftUI

struct DayDetailSheet: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject var manager: HydrationManager
    let day: Date

    @StateObject private var undo = DrinkDeletionUndo()
    @State private var addsPastDrink = false

    var body: some View {
        let detail = DayDetail.make(log: manager.log, day: day, calendar: .current,
                                    defaultGoalMl: manager.defaultTargetMl)
        VStack(spacing: 14) {
            header(detail)
            List {
                if manager.isLogReadOnly {
                    ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable)
                        .rowStyle(separator: false)
                }
                if detail.entries.isEmpty {
                    Text("Nothing logged on this day", comment: "Day detail empty state")
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                        .rowStyle()
                }
                ForEach(detail.entries) { entry in
                    DayEntryRow(manager: manager, entry: entry)
                        .rowStyle()
                        .swipeActions {
                            if !manager.isLogReadOnly {
                                Button(role: .destructive) { undo.remove(entry.event, from: manager) } label: {
                                    Label(String(localized: "Remove entry",
                                                 comment: "VoiceOver label of the delete button in today's log"),
                                          systemImage: "trash")
                                }
                            }
                        }
                }
                // Jamais pour un jour à venir : aucune heure n'y serait permise.
                if !manager.isLogReadOnly,
                   DayDetail.allowedDates(for: day, now: Date(), calendar: .current) != nil {
                    PastDrinkSection(manager: manager, day: day, isAdding: $addsPastDrink)
                        .rowStyle(separator: false)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le pavé décimal du formulaire n'a pas de touche Entrée.
            .modifier(KeyboardDoneToolbar())
            .modifier(FeltEdgeFade())
            .cardSurface(.card, tint: .deep)
        }
        .padding(.horizontal, LogFormFit.sheetMargin)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .drinkUndoPlate(undo, manager: manager, isAddingPastDrink: addsPastDrink)
        .presentationDetents([.medium, .large])
        .presentationBackground { ThemedWallpaper(style: manager.effectiveWallpaper) }
        .themedColorScheme()
    }

    // MARK: En-tête

    private func header(_ detail: DayDetail) -> some View {
        let hydrated = manager.displayValue(for: detail.hydratedMl)
        let goal = manager.displayValue(for: detail.goalMl)
        let titleBlock = HStack(spacing: 12) {
            DayRing(progress: detail.progress, reachedGoal: detail.reachedGoal)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                // L'année seulement pour un jour d'une autre année.
                Text(verbatim: DashboardText.dayTitle(day, now: Date(), calendar: .current))
                    .font(BrandFonts.display(20, relativeTo: .title3))
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: String(format: String(localized: "%@ / %@"), hydrated, goal))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnSky2)
                    .accessibilityLabel(Text(verbatim: DashboardText.dayValue(hydrated: hydrated, goal: goal)))
            }
        }
        // Très grand Dynamic Type : le bouton passe sous le titre au lieu de l'écraser.
        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    titleBlock
                    SheetDoneButton()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 8) {
                    titleBlock
                    Spacer(minLength: 8)
                    SheetDoneButton()
                }
            }
        }
        .padding(.horizontal, 4)
    }
}

/// Une prise du jour : heure (ou « Plus tôt »), pastille de la boisson,
/// « +25 cl · compte 20 cl ».
private struct DayEntryRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject var manager: HydrationManager
    let entry: DayDetail.Entry
    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 26

    var body: some View {
        let time = Group {
            if entry.event.isAggregate {
                Text("Earlier", comment: "Time label for a total imported from the previous version")
            } else {
                Text(entry.event.date, style: .time)
            }
        }
        .foregroundStyle(Brand.labelOnDark2)
        let badge = DrinkBadge(drink: entry.drink, diameter: badgeSize)
            .accessibilityLabel(Text(verbatim: manager.drinkName(entry.drink)))
        let amount = Text(verbatim: manager.logAmountText(for: entry.event))
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    time
                    HStack(spacing: 10) { badge; amount }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 10) {
                    time
                    Spacer()
                    badge
                    amount
                }
            }
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

/// Petit anneau : la part de l'objectif de l'époque, vert une fois atteint.
private struct DayRing: View {
    let progress: Double
    let reachedGoal: Bool
    /// Couleurs de l'anneau (pack Soutien), comme l'anneau d'Aujourd'hui.
    @Environment(\.ringColors) private var ring
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if isFelt {
            // Un trait plus large que 44 / 12 : sans couture ni eau, le boudin seul se lit.
            let size = FeltRingSize(diameter: 44, thickness: 7)
            ZStack {
                FeltRail(size: size)
                FeltTube(progress: min(progress, 1), tones: FeltPalette.of(scheme).ringTones(for: ring.theme, isGoalReached: reachedGoal), size: size)
            }
            .accessibilityHidden(true)
        } else {
            glass
        }
    }

    private var glass: some View {
        ZStack {
            Circle()
                .stroke(Brand.track, lineWidth: 5)
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(reachedGoal ? ring.goalEdge : ring.waterEdge, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(reachedGoal ? ring.goalGradient : ring.waterGradient,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}
