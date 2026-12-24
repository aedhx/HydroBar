//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, plaque « Annuler »
//  pour restaurer, prise oubliée en bas, puis « Réinitialiser ma journée »
//  (spec Personnalisation § 5) avec sa confirmation. Fond d'écran du site,
//  vitre profonde, lignes fines.
//

import SwiftUI

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @StateObject private var undo = DrinkDeletionUndo()
    @State private var addsPastDrink = false
    /// La confirmation de « Réinitialiser ma journée ».
    @State private var confirmsReset = false

    init(manager: HydrationManager) {
        self.manager = manager
        #if DEBUG
        // Captures de recette : `-HBLog form|undo|reset` ouvre le formulaire,
        // affiche la plaque Annuler ou la confirmation de réinitialisation.
        let debug = UserDefaults.standard.string(forKey: "HBLog")
        _addsPastDrink = State(initialValue: debug == "form")
        _undo = StateObject(wrappedValue: DrinkDeletionUndo(isShown: debug == "undo"))
        _confirmsReset = State(initialValue: debug == "reset")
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
                if let caffeine = manager.todayCaffeine {
                    caffeineRow(caffeine)
                        .rowStyle(separator: false)
                }
                PastDrinkSection(manager: manager, isAdding: $addsPastDrink)
                    .rowStyle(separator: false)
                // En bas, comme « Reset my day » sur le Mac ; seulement s'il y a
                // quelque chose à retirer.
                if !events.isEmpty && !manager.isLogReadOnly {
                    resetButton
                        .rowStyle(separator: false)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le champ de quantité du formulaire ouvre le pavé décimal, sans
            // touche Entrée : OK au-dessus du clavier pour le refermer.
            .modifier(KeyboardDoneToolbar())
            .modifier(FeltEdgeFade())
            .cardSurface(.card, tint: .deep)
        }
        .padding(.horizontal, LogFormFit.sheetMargin)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .drinkUndoPlate(undo, manager: manager, isAddingPastDrink: addsPastDrink)
        // Une alerte et non une feuille d'actions : sur iPhone, la feuille
        // rattachée à la vue masque son bouton Annuler (même choix que
        // l'abandon d'un défi). L'alerte montre toujours les deux boutons.
        .alert(Text("Reset your day?", comment: "Confirmation title before removing all of today's drinks"),
               isPresented: $confirmsReset) {
            Button(String(localized: "Cancel", comment: "Cancel button"), role: .cancel) {}
            Button(String(localized: "Reset my day", comment: "Button to reset daily progress"), role: .destructive) {
                undo.resetDay(manager)
                HapticsService.shared.play(HapticPatterns.reset)
            }
        } message: {
            Text("The \(events.count) drinks logged today will be removed. You can undo right after.",
                 comment: "Confirmation message before resetting the day; %lld is the number of drinks")
        }
        .presentationBackground { ThemedWallpaper(style: manager.effectiveWallpaper) }
        .themedColorScheme()
    }

    private var header: some View {
        HStack {
            Text("Today", comment: "Title for today's view")
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                // Aux plus grandes tailles, le mot rapetisse au lieu de se couper en deux.
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            SheetDoneButton()
        }
        .padding(.horizontal, 4)
    }

    /// L'estimation du jour, qui ouvre la fiche sur la caféine. La même ligne
    /// et la même couleur au-dessus du repère : une information, pas un reproche.
    private func caffeineRow(_ estimate: Caffeine.DayEstimate) -> some View {
        KnowledgeCardButton(card: .caffeineLimit) {
            HStack(spacing: 8) {
                Text(verbatim: CoachText.caffeine(estimate))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "info.circle")
                    .foregroundStyle(Brand.waterLight)
                    .accessibilityHidden(true)
            }
            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
            .monospacedDigit()
            .foregroundStyle(Brand.labelOnDark2)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityHint(Text(verbatim: CoachText.caffeineHint))
    }

    /// Discret, sous la prise oubliée : le geste est rare et se confirme.
    private var resetButton: some View {
        Button { confirmsReset = true } label: {
            Label(String(localized: "Reset my day", comment: "Button to reset daily progress"),
                  systemImage: "arrow.counterclockwise")
                .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
    }
}
