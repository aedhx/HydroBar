//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, plaque « Annuler »
//  pour restaurer, prise oubliée en bas. Fond d'écran du site, vitre
//  profonde, lignes fines.
//

import SwiftUI
import UIKit

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsUndo = false
    @State private var undoToken = 0
    @State private var addsPastDrink = false
    @State private var removedAmountMl: Double?

    init(manager: HydrationManager) {
        self.manager = manager
        #if DEBUG
        // Captures de recette : `-HBLog form|undo` ouvre le formulaire ou
        // affiche la plaque Annuler.
        let debug = UserDefaults.standard.string(forKey: "HBLog")
        _addsPastDrink = State(initialValue: debug == "form")
        _showsUndo = State(initialValue: debug == "undo")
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
                                removedAmountMl = event.amountMl
                                manager.removeEvent(id: event.id)
                                offerUndo()
                            } label: {
                                Label(String(localized: "Remove entry",
                                             comment: "VoiceOver label of the delete button in today's log"),
                                      systemImage: "trash")
                            }
                        }
                }
                pastDrinkSection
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
        // `undo()` annule la dernière action : dès qu'une prise est ajoutée
        // (ou que le formulaire s'ouvre pour en ajouter une), « Annuler »
        // retirerait cette prise au lieu de rendre celle supprimée.
        .onChange(of: addsPastDrink) { if addsPastDrink { withdrawUndo() } }
        .onChange(of: manager.log.events.count) { old, new in if new > old { withdrawUndo() } }
        .presentationBackground { WallpaperView() }
        .preferredColorScheme(.dark)
    }

    /// « Drink deleted · 20 cl » : la quantité reprend la mise en forme du journal.
    private var undoMessage: String {
        let base = String(localized: "Drink deleted",
                          comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }

    private var header: some View {
        HStack {
            Text("Today", comment: "Title for today's view")
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
            Spacer()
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

    @ViewBuilder private var pastDrinkSection: some View {
        if addsPastDrink {
            // Dans une ligne de liste, un bouton au style par défaut fait de
            // toute la ligne sa zone de tap : un tap sur « Annuler »
            // déclenchait aussi « Ajouter ». Sans bordure, chaque bouton ne
            // répond qu'à son propre tap.
            PastDrinkForm(manager: manager) { addsPastDrink = false }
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

    /// La plaque reste cinq secondes (dix avec VoiceOver, le temps
    /// d'atteindre le bouton) ; une nouvelle suppression la relance.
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

    /// Retire la plaque et périme son minuteur.
    private func withdrawUndo() {
        undoToken += 1
        showsUndo = false
    }
}

extension View {
    /// Ligne de liste transparente, filet blanc à 12 %. Partagée par le
    /// journal du jour et le détail d'un jour.
    func rowStyle(separator: Bool = true) -> some View {
        listRowBackground(Color.clear)
            .listRowSeparatorTint(Brand.hairline)
            .listRowSeparator(separator ? .visible : .hidden)
            .listRowInsets(EdgeInsets(top: 8, leading: 18, bottom: 8, trailing: 18))
    }
}
