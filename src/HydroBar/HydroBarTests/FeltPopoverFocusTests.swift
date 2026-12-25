//
//  FeltPopoverFocusTests.swift
//  HydroBarTests
//
//  L'anneau du clavier de la Feutrine, bouton par bouton. Hors écran, rien ne
//  prend le clavier : on demande tous les anneaux à la fois, et on les compte.
//

#if os(macOS)
import SwiftUI
import Testing
@testable import HydroBar

@Suite(.serialized) @MainActor struct FeltPopoverFocusTests {
    private let manager = HydrationManager.shared

    /// Les anneaux que cette page peut montrer ; image avec `HB_CARDS_DIR`.
    private func rings(_ page: some View, isFelt: Bool = true, showsEvery: Bool = true, png: String? = nil) throws -> Int {
        var count = 0
        let view = page
            .padding(8)
            .frame(width: 320)
            .modifier(PopoverCard())
            .modifier(PopoverGround())
            .onPreferenceChange(FeltFocusCount.self) { count = $0 }
            .environment(\.showsEveryFocusRing, showsEvery)
            .environment(\.isFelt, isFelt)
            .environment(\.cardStyle, isFelt ? .felt : .glass)
            .environmentObject(SupportStore(flavour: .appStore))
        for dark in [false, true] {
            _ = try ScreenPixels(view, dark: dark, png: png.map { "17-anneaux-\($0)-\(dark ? "nuit" : "jour")" })
        }
        let host = NSHostingView(rootView: view)
        host.setFrameSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        return count
    }

    /// Chaque pastille, et « Toutes… ».
    @Test func everyDrinkChip() throws {
        let row = DrinkChipRow(manager: manager, selectedID: .constant(DrinkCatalog.waterID))
        #expect(try rings(row, png: "boissons") == manager.visibleDrinks.count + 1)
        #expect(try rings(row, showsEvery: false) == 0)
        #expect(try rings(row, isFelt: false) == 0, "le Verre garde l'anneau du système")
    }

    @Test func theFiltersAndShowAll() throws {
        for (query, count) in [(DashboardQuery(), 1), (DashboardQuery(drinkIDs: ["coffee"]), 2)] {
            #expect(try rings(DashboardQueryBar(query: .constant(query), drinks: manager.visibleDrinks, drinkName: DrinkCatalog.displayName),
                              png: "filtres-\(count)") == count)
        }
    }

    /// L'alerte rouge et la bleue : un anneau blanc, à 3:1 au moins sur les deux.
    @Test func theCallButtons() throws {
        for alert in [HealthAlert.emergency, .distress] { #expect(try rings(HealthAlertView(alert: alert, number: "112"), png: "\(alert)") == 1) }
        let white = FeltTone(0xFFFFFF)
        for tone in [FeltTone(0xBF1724), FeltPalette.day.action, FeltPalette.night.action] { #expect(white.contrast(with: tone) >= 3) }
    }

    /// Le menu des moments, « Annuler » et « Enregistrer » ; avec un moment choisi, « Retirer ».
    @Test func theCueEditor() throws {
        #expect(try rings(HabitCueEditorMac(manager: manager, draft: .constant(manager.habitCueDraft()), onClose: {}), png: "declic") == 3)
    }

    @Test func theChallengeSummary() throws {
        #expect(try rings(ChallengeSummaryButtons {} onClose: {} chooser: { label in Menu { Button("Défi") {} } label: { label } }
            .controlSize(.small), png: "defi") == 3)
    }

    /// Une case par jour du calendrier.
    @Test func everyDayOfTheCalendar() throws {
        for period in [DashboardPeriod.month, .year] {
            let snapshot = Dashboard.snapshot(log: manager.journal.log, query: DashboardQuery(period: period), now: Date(), calendar: .current, defaultGoalMl: 2000), days = snapshot.allDays.count
            #expect(days > 27)
            #expect(try rings(DashboardCalendarView(snapshot: snapshot, unit: .cl, onOpenDay: { _ in }).equatable(), png: "calendrier-\(period.rawValue)") == days)
        }
    }
}
#endif
