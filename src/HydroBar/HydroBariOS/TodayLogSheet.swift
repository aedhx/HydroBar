//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, plaque « Annuler »
//  pour restaurer, prise oubliée en bas. Fond d'écran du site, vitre
//  profonde, lignes fines.
//

import SwiftUI

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @StateObject private var undo = DrinkDeletionUndo()
    @State private var addsPastDrink = false

    init(manager: HydrationManager) {
        self.manager = manager
        #if DEBUG
        // Captures de recette : `-HBLog form|undo` ouvre le formulaire ou
        // affiche la plaque Annuler.
        let debug = UserDefaults.standard.string(forKey: "HBLog")
        _addsPastDrink = State(initialValue: debug == "form")
        _undo = StateObject(wrappedValue: DrinkDeletionUndo(isShown: debug == "undo"))
        #endif
    }

    var body: some View {
        let events = manager.todayEvents
        VStack(spacing: 14) {
            header
            List {
                if events.isEmpty {
                    Text("Nothing logged yet today.", comment: "Empty state of today's log")
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                        .rowStyle()
                }
                ForEach(events) { event in
                    LogEventRow(manager: manager, event: event)
                        .rowStyle()
                        .swipeActions {
                            Button(role: .destructive) {
                                undo.remove(event, from: manager)
                            } label: {
                                Label(String(localized: "Remove entry",
                                             comment: "VoiceOver label of the delete button in today's log"),
                                      systemImage: "trash")
                            }
                        }
                }
                PastDrinkSection(manager: manager, isAdding: $addsPastDrink)
                    .rowStyle(separator: false)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le champ de quantité du formulaire ouvre le pavé décimal, sans
            // touche Entrée : OK au-dessus du clavier pour le refermer.
            .modifier(KeyboardDoneToolbar())
            .glassPane(.deep, cornerRadius: 26)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .drinkUndoPlate(undo, manager: manager, isAddingPastDrink: addsPastDrink)
        .presentationBackground { WallpaperView() }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Text("Today", comment: "Title for today's view")
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            SheetDoneButton()
        }
        .padding(.horizontal, 4)
    }
}
