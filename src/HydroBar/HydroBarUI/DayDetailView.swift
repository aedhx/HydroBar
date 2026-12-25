//
//  DayDetailView.swift
//  HydroBar
//
//  Détail d'un jour dans le popover Mac (spec § 6) : il prend la place des
//  statistiques, avec un retour. Prises du jour, suppression au survol ou
//  par le menu contextuel (⌘Z annule, comme dans le journal du jour), prise
//  oubliée en ligne, limitée à ce jour.
//

#if os(macOS)
import SwiftUI

struct DayDetailView: View {
    @ObservedObject var manager: HydrationManager
    let day: Date
    let onBack: () -> Void

    @State private var isAddingPastDrink = false
    @State private var hoveredID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Un jour : recherche dichotomique puis quelques prises, sans coût.
        let detail = DayDetail.make(log: manager.log, day: day, calendar: .current,
                                    defaultGoalMl: manager.defaultTargetMl)
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onBack) {
                Label(String(localized: "Statistics", comment: "Title for statistics view"),
                      systemImage: "chevron.left")
                    .font(Theme.Font.calloutMedium)
                    .contentShape(Rectangle())
            }
            .popoverPlainButton()
            .foregroundStyle(Theme.label2)

            summary(detail)

            if manager.isLogReadOnly {
                ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable)
            }

            if detail.entries.isEmpty {
                Text("Nothing logged on this day", comment: "Day detail empty state")
                    .font(Theme.Font.callout)
                    .foregroundStyle(Theme.label2)
            } else {
                VStack(spacing: 2) {
                    ForEach(detail.entries) { entry in
                        row(entry)
                            .transition(.opacity)
                    }
                }
                .animation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion),
                           value: detail.entries.map(\.id))
            }

            // Jamais pour un jour à venir : aucune heure n'y serait permise.
            if !manager.isLogReadOnly,
               DayDetail.allowedDates(for: day, now: Date(), calendar: .current) != nil {
                if isAddingPastDrink {
                    PastDrinkForm(manager: manager, day: day) { isAddingPastDrink = false }
                } else {
                    Button { isAddingPastDrink = true } label: {
                        Label(String(localized: "Add an Earlier Drink…",
                                     comment: "Button to log a drink at a past date or time"),
                              systemImage: "clock.arrow.circlepath")
                            .font(Theme.Font.caption)
                    }
                    .popoverPlainButton()
                    .foregroundStyle(Theme.label2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: En-tête

    private func summary(_ detail: DayDetail) -> some View {
        let hydrated = manager.displayValue(for: detail.hydratedMl)
        let goal = manager.displayValue(for: detail.goalMl)
        return VStack(alignment: .leading, spacing: 6) {
            Text(day, format: .dateTime.weekday(.wide).day().month(.wide).year())
                .font(Theme.Font.bodyEmphasis)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: String(format: String(localized: "%@ / %@"), hydrated, goal))
                .font(Theme.Font.controlMedium)
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: DashboardText.dayValue(hydrated: hydrated, goal: goal)))
            // L'objectif de l'époque, pas celui d'aujourd'hui.
            DayProgressBar(progress: min(detail.progress, 1), isGoalReached: detail.reachedGoal)
                .accessibilityHidden(true)
        }
    }

    // MARK: Lignes

    private func row(_ entry: DayDetail.Entry) -> some View {
        let event = entry.event
        return HStack(spacing: 10) {
            Group {
                if event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(event.date.formatted(date: .omitted, time: .shortened))
                }
            }
            .font(Theme.Font.mono)
            .foregroundStyle(Theme.label2)
            .frame(width: 64, alignment: .leading)

            HStack(spacing: 5) {
                DrinkIcon(drink: entry.drink, textStyle: .callout, label: manager.drinkName(entry.drink))
                    .frame(minWidth: 16)
                Text(verbatim: manager.logAmountText(for: event))
                    .font(Theme.Font.bodyMedium)
                    .lineLimit(1)
                    // « +25 cl · compte 20 cl » se serre un peu au lieu de se couper.
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 0)

            if !manager.isLogReadOnly {
                Button { manager.removeEvent(id: event.id) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(Theme.Font.body)
                        .foregroundStyle(Theme.label2)
                }
                .popoverPlainButton()
                // Au survol de la ligne (spec § 6) ; VoiceOver passe par l'action de la ligne.
                .opacity(hoveredID == event.id ? 1 : 0)
                .help(String(localized: "Remove this entry (⌘Z to undo)",
                             comment: "Tooltip of the delete button in today's log"))
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(6)
        .contentShape(Rectangle())
        .onHover { inside in
            if inside {
                hoveredID = event.id
            } else if hoveredID == event.id {
                hoveredID = nil
            }
        }
        .contextMenu {
            if !manager.isLogReadOnly {
                Button(role: .destructive) { manager.removeEvent(id: event.id) } label: {
                    Text("Remove entry", comment: "VoiceOver label of the delete button in today's log")
                }
            }
        }
        .accessibilityElement(children: .combine)
        // Lecture seule : aucune action, plutôt qu'une action qui ne fait rien.
        .accessibilityActions {
            if !manager.isLogReadOnly {
                Button { manager.removeEvent(id: event.id) } label: {
                    Text("Remove entry", comment: "VoiceOver label of the delete button in today's log")
                }
            }
        }
    }
}

/// La barre du système, ou une bande d'aplats de la palette, à la même hauteur.
private struct DayProgressBar: View {
    let progress: Double
    let isGoalReached: Bool
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let bar = ProgressView(value: progress).tint(isGoalReached ? Theme.goal : Theme.water)
        if isFelt {
            let palette = FeltPalette.of(scheme)
            bar.hidden().overlay {
                GeometryReader { proxy in
                    Capsule().fill(Color(palette.emptyCell))
                        .overlay(alignment: .leading) {
                            Capsule().fill(Color(isGoalReached ? palette.barGoal : palette.barWater)).frame(width: proxy.size.width * progress)
                        }
                }
                .frame(height: 6)
            }
        } else {
            bar
        }
    }
}
#endif
