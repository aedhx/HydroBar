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
import UIKit

struct DayDetailSheet: View {
    @ObservedObject var manager: HydrationManager
    let day: Date

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsUndo = false
    @State private var undoToken = 0
    @State private var addsPastDrink = false
    @State private var removedAmountMl: Double?

    var body: some View {
        let detail = DayDetail.make(log: manager.log, day: day, calendar: .current,
                                    defaultGoalMl: manager.defaultTargetMl)
        VStack(spacing: 14) {
            header(detail)
            List {
                if manager.isLogReadOnly {
                    ReadOnlyNotice()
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
                                Button(role: .destructive) { remove(entry.event) } label: {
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
                    pastDrinkSection
                        .rowStyle(separator: false)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le pavé décimal du formulaire n'a pas de touche Entrée.
            .modifier(KeyboardDoneToolbar())
            .glassPane(.deep, cornerRadius: 26)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) {
            if showsUndo {
                NotificationPlate(title: "HydroBar",
                                  message: undoMessage,
                                  actionTitle: String(localized: "Undo", comment: "Undo menu item")) {
                    _ = manager.undo()
                    showsUndo = false
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: showsUndo)
        // `undo()` annule la dernière action : après un ajout, « Annuler »
        // retirerait la prise ajoutée au lieu de rendre celle supprimée.
        .onChange(of: addsPastDrink) { if addsPastDrink { withdrawUndo() } }
        .onChange(of: manager.log.events.count) { old, new in if new > old { withdrawUndo() } }
        .presentationDetents([.medium, .large])
        .presentationBackground { WallpaperView() }
        .preferredColorScheme(.dark)
    }

    // MARK: En-tête

    private func header(_ detail: DayDetail) -> some View {
        let hydrated = manager.displayValue(for: detail.hydratedMl)
        let goal = manager.displayValue(for: detail.goalMl)
        return HStack(spacing: 12) {
            DayRing(progress: detail.progress, reachedGoal: detail.reachedGoal)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(day, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(BrandFonts.display(20, relativeTo: .title3))
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: String(format: String(localized: "%@ / %@"), hydrated, goal))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark2)
                    .accessibilityLabel(Text(verbatim: DashboardText.dayValue(hydrated: hydrated, goal: goal)))
            }
            Spacer(minLength: 8)
            Button { dismiss() } label: {
                Text("Done", comment: "Onboarding navigation")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(Brand.glassControl))
                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, 4)
    }

    // MARK: Prise oubliée

    @ViewBuilder private var pastDrinkSection: some View {
        if addsPastDrink {
            // Boutons sans bordure : chacun ne répond qu'à son propre tap.
            PastDrinkForm(manager: manager, day: day) { addsPastDrink = false }
                .buttonStyle(.borderless)
                .tint(Brand.waterLight)
                .padding(4)
                .glassPane(.dark, cornerRadius: 18)
        } else {
            Button { addsPastDrink = true } label: {
                Label(String(localized: "Add an Earlier Drink…",
                             comment: "Button to log a drink at a past date or time"),
                      systemImage: "clock.arrow.circlepath")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Brand.glassControl))
                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
        }
    }

    // MARK: Suppression et annulation (comme TodayLogSheet)

    private func remove(_ event: IntakeEvent) {
        removedAmountMl = event.amountMl
        manager.removeEvent(id: event.id)
        offerUndo()
    }

    /// « Boisson supprimée · 20 cl ».
    private var undoMessage: String {
        let base = String(localized: "Drink deleted",
                          comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }

    /// Cinq secondes (dix avec VoiceOver) ; une nouvelle suppression relance.
    private func offerUndo() {
        showsUndo = true
        AccessibilityNotification.Announcement(undoMessage).post()
        undoToken += 1
        let token = undoToken
        let delay: TimeInterval = UIAccessibility.isVoiceOverRunning ? 10 : 5
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if token == undoToken { showsUndo = false }
        }
    }

    private func withdrawUndo() {
        undoToken += 1
        showsUndo = false
    }
}

/// Une prise du jour : heure (ou « Plus tôt »), pastille de la boisson,
/// « +25 cl · compte 20 cl ».
private struct DayEntryRow: View {
    @ObservedObject var manager: HydrationManager
    let entry: DayDetail.Entry
    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 26

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if entry.event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(entry.event.date, style: .time)
                }
            }
            .foregroundStyle(Brand.labelOnDark2)
            Spacer()
            DrinkBadge(drink: entry.drink, diameter: badgeSize)
                .accessibilityLabel(Text(verbatim: manager.drinkName(entry.drink)))
            Text(verbatim: manager.logAmountText(for: entry.event))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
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

    var body: some View {
        ZStack {
            Circle()
                .stroke(Brand.track, lineWidth: 5)
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(reachedGoal ? Brand.goalGradient : Brand.waterGradient,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}
