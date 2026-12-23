//
//  DrinksWatchView.swift
//  HydroBarWatch
//
//  L'écran Boissons (spec Apple Watch § 4.2) : les touches de l'app. Un tap
//  rend la touche à `TodayWatchView`, qui note et referme.
//

import SwiftUI

struct DrinksWatchView: View {
    let snapshot: HydrationSnapshot?
    let pick: (SnapshotPreset) -> Void
    @Environment(\.isLuminanceReduced) private var isDimmed
    @ScaledMetric(relativeTo: .body) private var size = DrinkRow.textSize

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    let keys = WatchAmounts.keys(snapshot: snapshot)
                    ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                        Button { pick(key) } label: { DrinkRow(key: key, unit: snapshot.displayUnit, size: size) }
                    }
                    if keys.isEmpty {
                        WatchNote(text: .noKeys, size: size)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .hidesDrinks(isDimmed)
            .navigationTitle(Text("Drinks", comment: "Watch: title of the list of the app's keys, and VoiceOver label of its button"))
        }
    }
}
