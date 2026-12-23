//
//  LogWatchView.swift
//  HydroBarWatch
//
//  L'écran Journal (spec Apple Watch § 4.3) : les prises du jour, la plus
//  récente en haut, et la série que l'iPhone affiche.
//

import SwiftUI

struct LogWatchView: View {
    let remove: (UUID) -> Void
    @ObservedObject private var store = WatchStore.shared
    @Environment(\.isLuminanceReduced) private var isDimmed
    @ScaledMetric(relativeTo: .body) private var size = DrinkRow.textSize

    var body: some View {
        NavigationStack {
            // À la minute : passé minuit, la liste se vide sans rouvrir l'écran.
            TimelineView(.everyMinute) { context in
                if let snapshot = store.snapshot(at: context.date) {
                    list(store.drinks(at: context.date), snapshot: snapshot)
                }
            }
            .navigationTitle(Text("Today's Log", comment: "Watch: title of the list of today's drinks, and VoiceOver label of its button"))
        }
    }

    private func list(_ drinks: [WatchDrink], snapshot: HydrationSnapshot) -> some View {
        List {
            ForEach(drinks) { drink in
                DrinkRow(drink: drink, unit: snapshot.displayUnit, isWaiting: store.isWaiting(drink.id), size: size)
                    // Pas de balayage complet : rien ne rend ici une prise supprimée.
                    .swipeActions(allowsFullSwipe: false) {
                        Button(role: .destructive) { remove(drink.id) } label: {
                            Label(String(localized: "Remove entry", comment: "Watch: VoiceOver label of the delete button in today's log"),
                                  systemImage: "trash")
                        }
                    }
            }
            if drinks.isEmpty {
                WatchNote(text: .emptyLog, size: size)
                    .listRowBackground(Color.clear)
            }
            if let streak = snapshot.streak {
                WatchStreakLine(streak: streak, size: size)
                    .listRowBackground(Color.clear)
            }
        }
        .hidesDrinks(isDimmed)
    }
}
