//
//  TodayLogView.swift
//  HydroBar
//
//  Journal du jour (roadmap F17) : ce qui a été enregistré aujourd'hui, avec la
//  possibilité de retirer une prise sans toucher aux autres. Avant, les seules
//  corrections possibles étaient l'annulation de la dernière prise et le reset
//  de toute la journée.
//

import SwiftUI

struct TodayLogView: View {
    @ObservedObject var manager: HydrationManager

    /// Replié par défaut : le popover reste centré sur l'anneau et les presets.
    @AppStorage("todayLogExpanded") private var isExpanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAddingPastDrink = false

    var body: some View {
        let events = manager.todayEvents

        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(Theme.Font.footnoteEmphasis)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    Text(String(format: String(localized: "Today's log (%lld)",
                                               comment: "Disclosure title for today's intake list; %lld is the number of entries"),
                                events.count))
                        .font(Theme.Font.calloutMedium)
                    Spacer()
                }
                .foregroundColor(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Shows or hides the list of today's entries",
                                    comment: "VoiceOver hint for the today's log disclosure"))

            if isExpanded {
                if events.isEmpty {
                    Text("Nothing logged yet today.", comment: "Empty state of today's log")
                        .font(Theme.Font.callout)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                } else {
                    ScrollView {
                        VStack(spacing: 2) {
                            // Une prise ajoutée glisse en tête, une prise
                            // supprimée se replie (v2).
                            ForEach(events) { event in
                                row(for: event)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }
                        }
                        .animation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion),
                                   value: events.map(\.id))
                    }
                    .frame(maxHeight: 150)
                }

                if let caffeine = manager.todayCaffeine { caffeineLine(caffeine) }

                if isAddingPastDrink {
                    PastDrinkForm(manager: manager) { isAddingPastDrink = false }
                } else {
                    Button {
                        isAddingPastDrink = true
                    } label: {
                        Label(String(localized: "Add an Earlier Drink…", comment: "Button to log a drink at a past date or time"),
                              systemImage: "clock.arrow.circlepath")
                            .font(Theme.Font.caption)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
                }
            }
        }
    }

    /// L'estimation du jour, qui ouvre la fiche sur la caféine. La même ligne
    /// et la même couleur au-dessus du repère : une information, pas un reproche.
    private func caffeineLine(_ estimate: Caffeine.DayEstimate) -> some View {
        KnowledgeCardButton(card: .caffeineLimit) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(verbatim: CoachText.caffeine(estimate))
                    .monospacedDigit()
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "info.circle")
                    .foregroundStyle(Theme.water)
                    .accessibilityHidden(true)
            }
            .font(Theme.Font.caption)
            .foregroundStyle(.secondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(verbatim: CoachText.caffeineHint))
    }

    /// « 12:35 PM » demande plus de place que « 12:35 » : ailleurs, elle revient
    /// à la quantité (« +20 cl · compte 16 cl »), qui était coupée.
    private static var timeWidth: CGFloat {
        switch Locale.current.hourCycle {
        case .oneToTwelve, .zeroToEleven: 64
        default: 44
        }
    }

    private func row(for event: IntakeEvent) -> some View {
        HStack(spacing: 10) {
            Group {
                if event.isAggregate {
                    // Total repris de la v1 : il n'a pas d'heure réelle.
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(event.date.formatted(date: .omitted, time: .shortened))
                }
            }
            .font(Theme.Font.mono)
            .foregroundColor(.secondary)
            .fixedSize()
            .frame(minWidth: Self.timeWidth, alignment: .leading)

            let drink = manager.drink(withID: event.drinkID)
            HStack(spacing: 5) {
                DrinkIcon(drink: drink, textStyle: .callout, label: manager.drinkName(drink))
                    .frame(minWidth: 16)
                Text(verbatim: manager.logAmountText(for: event))
                    .font(Theme.Font.bodyMedium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer()

            Button {
                manager.removeEvent(id: event.id)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(Theme.Font.body)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help(String(localized: "Remove this entry (⌘Z to undo)",
                         comment: "Tooltip of the delete button in today's log"))
            .accessibilityLabel(Text("Remove entry", comment: "VoiceOver label of the delete button in today's log"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(6)
    }
}
