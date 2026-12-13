//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, bandeau « Annuler »
//  pour restaurer, prise oubliée en bas.
//

import SwiftUI

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsUndo = false
    @State private var undoToken = 0
    @State private var addsPastDrink = false

    var body: some View {
        let events = manager.todayEvents
        NavigationStack {
            List {
                Section {
                    if events.isEmpty {
                        Text("Nothing logged yet today.", comment: "Empty state of today's log")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(events) { event in
                        LogEventRow(manager: manager, event: event)
                            .swipeActions {
                                Button(role: .destructive) {
                                    manager.removeEvent(id: event.id)
                                    offerUndo()
                                } label: {
                                    Label(String(localized: "Remove entry",
                                                 comment: "VoiceOver label of the delete button in today's log"),
                                          systemImage: "trash")
                                }
                            }
                    }
                }
                Section {
                    if addsPastDrink {
                        // Dans une ligne de liste, un bouton au style par défaut
                        // fait de toute la ligne sa zone de tap : un tap sur
                        // « Annuler » déclenchait aussi « Ajouter ». Sans bordure,
                        // chaque bouton ne répond qu'à son propre tap.
                        PastDrinkForm(manager: manager) { addsPastDrink = false }
                            .buttonStyle(.borderless)
                    } else {
                        Button {
                            addsPastDrink = true
                        } label: {
                            Label(String(localized: "Add an Earlier Drink…",
                                         comment: "Button to log a drink at a past date or time"),
                                  systemImage: "clock.arrow.circlepath")
                        }
                    }
                }
            }
            .navigationTitle(Text("Today", comment: "Title for today's view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
            .overlay(alignment: .bottom) {
                if showsUndo {
                    Button {
                        _ = manager.undo()
                        showsUndo = false
                    } label: {
                        Label(String(localized: "Undo", comment: "Undo menu item"),
                              systemImage: "arrow.uturn.backward")
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(.regularMaterial))
                    }
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion), value: showsUndo)
        }
    }

    /// Le bandeau reste cinq secondes ; une nouvelle suppression le relance.
    private func offerUndo() {
        showsUndo = true
        undoToken += 1
        let token = undoToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            if token == undoToken { showsUndo = false }
        }
    }
}
