//
//  DrinkSheetParts.swift
//  HydroBariOS
//
//  Ce que partagent le journal du jour (TodayLogSheet) et le détail d'un
//  jour (DayDetailSheet) : la suppression avec plaque « Annuler » et son
//  minuteur, le bouton OK de l'en-tête, la prise oubliée en bas de liste
//  et le style des lignes.
//

import SwiftUI
import UIKit

// MARK: - Suppression et annulation

/// L'état de la plaque « Annuler » : visible ou non, la quantité supprimée,
/// et le jeton qui périme un minuteur dépassé.
@MainActor
final class DrinkDeletionUndo: ObservableObject {
    /// Ce que la plaque propose de rendre : une prise, ou toute la journée.
    enum Kind { case drink, day }

    @Published private(set) var isShown: Bool
    @Published private(set) var removedAmountMl: Double?
    @Published private(set) var kind: Kind = .drink
    private var token = 0
    private var check: DeletionPlateCheck?

    /// `isShown` : plaque visible d'emblée (capture de recette `-HBLog undo`).
    init(isShown: Bool = false) {
        self.isShown = isShown
    }

    /// Supprime la prise et propose de l'annuler.
    func remove(_ event: IntakeEvent, from manager: HydrationManager) {
        kind = .drink
        removedAmountMl = event.amountMl
        manager.removeEvent(id: event.id)
        offer(manager)
    }

    /// « Réinitialiser ma journée » (spec Personnalisation § 5) : retire les
    /// prises du jour par le chemin du Mac (`resetDay` : pierres tombales
    /// synchronisées, échantillons Santé retirés) et propose de les rendre
    /// toutes. La plaque montre la part comptée retirée.
    func resetDay(_ manager: HydrationManager) {
        guard !manager.todayEvents.isEmpty else { return }
        kind = .day
        removedAmountMl = manager.currentMl
        manager.resetDay()
        offer(manager)
    }

    /// « Drink deleted · 20 cl » ou « Day reset · 1,2 L » : la quantité
    /// reprend la mise en forme du journal.
    func message(_ manager: HydrationManager) -> String {
        let base = kind == .day
            ? String(localized: "Day reset", comment: "Undo plate message after resetting the day in today's log")
            : String(localized: "Drink deleted", comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }

    /// Le bouton de la plaque : rend la prise supprimée, ou toute la journée
    /// après une réinitialisation. Rien si le journal a bougé depuis.
    func undo(_ manager: HydrationManager) {
        if stillOffers(manager) { _ = manager.undo() }
        isShown = false
    }

    /// Le journal est-il encore tel que la suppression l'a laissé ?
    func stillOffers(_ manager: HydrationManager) -> Bool {
        check?.stillOffers(eventCount: manager.log.events.count) ?? false
    }

    /// Retire la plaque et périme son minuteur.
    func withdraw() {
        token += 1
        isShown = false
    }

    /// La plaque reste cinq secondes (dix avec VoiceOver, le temps
    /// d'atteindre le bouton) ; une nouvelle suppression la relance.
    private func offer(_ manager: HydrationManager) {
        check = DeletionPlateCheck(eventCount: manager.log.events.count)
        isShown = true
        AccessibilityNotification.Announcement(message(manager)).post()
        token += 1
        let current = token
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, current == self.token else { return }
            self.isShown = false
        }
    }
}

/// La plaque « Annuler » en bas de la feuille, et ce qui la retire.
private struct DrinkUndoPlate: ViewModifier {
    @ObservedObject var undo: DrinkDeletionUndo
    @ObservedObject var manager: HydrationManager
    let isAddingPastDrink: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if undo.isShown {
                    NotificationPlate(title: "HydroBar",
                                      message: undo.message(manager),
                                      actionTitle: String(localized: "Undo", comment: "Undo menu item")) {
                        undo.undo(manager)
                        HapticsService.shared.play(HapticPatterns.undo)
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: undo.isShown)
            // `undo()` annule la dernière action : dès qu'une prise est ajoutée
            // ou retirée ailleurs (Siri), ou que le formulaire s'ouvre pour en
            // ajouter une, « Annuler » ne rendrait plus celle supprimée.
            .onChange(of: isAddingPastDrink) { if isAddingPastDrink { undo.withdraw() } }
            .onChange(of: manager.log.events.count) { if !undo.stillOffers(manager) { undo.withdraw() } }
    }
}

extension View {
    /// Plaque « Annuler » d'une feuille de prises.
    func drinkUndoPlate(_ undo: DrinkDeletionUndo, manager: HydrationManager,
                        isAddingPastDrink: Bool) -> some View {
        modifier(DrinkUndoPlate(undo: undo, manager: manager, isAddingPastDrink: isAddingPastDrink))
    }
}

// MARK: - En-tête et lignes

/// « OK » en capsule de verre : ferme la feuille.
struct SheetDoneButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Text("Done", comment: "Onboarding navigation")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background { PieceFill(Capsule(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
                .overlay { GlassRim(Capsule(), Brand.glassControlRim) }
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

/// « Ajouter une boisson oubliée… », puis le formulaire à sa place. `day` :
/// limité à ce jour (détail d'un jour), sinon l'année écoulée (journal).
struct PastDrinkSection: View {
    @ObservedObject var manager: HydrationManager
    var day: Date?
    @Binding var isAdding: Bool

    var body: some View {
        if isAdding {
            // Dans une ligne de liste, un bouton au style par défaut fait de
            // toute la ligne sa zone de tap : un tap sur « Annuler »
            // déclenchait aussi « Ajouter ». Sans bordure, chaque bouton ne
            // répond qu'à son propre tap.
            PastDrinkForm(manager: manager, day: day,
                          onAdded: { HapticsService.shared.play(HapticPatterns.pour(volumeMl: $0)) }) { isAdding = false }
                .buttonStyle(.borderless)
                .tint(Brand.waterLight)
                // Une seule surface, sans seconde vitre dans celle du journal
                // (spec Correctifs perso § 1) : le puits plat du panneau du
                // mode Modifier, la même marge de 14 pt sur les quatre côtés.
                .padding(LogFormFit.panelPadding)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
        } else {
            Button { isAdding = true } label: {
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
}

extension View {
    /// Ligne de liste transparente, filet blanc à 12 %.
    func rowStyle(separator: Bool = true) -> some View {
        listRowBackground(Color.clear)
            .listRowSeparatorTint(Brand.hairline)
            .listRowSeparator(separator ? .visible : .hidden)
            .listRowInsets(EdgeInsets(top: 8, leading: LogFormFit.rowInset, bottom: 8, trailing: LogFormFit.rowInset))
    }
}
