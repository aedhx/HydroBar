//
//  OutsideActionTests.swift
//  HydroBarTests
//
//  Ce qui se fait sans ouvrir l'app : Siri, widget, notification.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct OutsideActionTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func makeStore(_ events: [IntakeEvent]) -> HydrationStore {
        HydrationStore(log: IntakeLog(events: events), calendar: utc, now: { self.at(15, 18) })
    }

    // MARK: Annuler la dernière boisson

    @Test func theLatestDrinkGoesEvenAfterADeletion() {
        let morning = IntakeEvent(date: at(15, 9), amountMl: 250)
        let noon = IntakeEvent(date: at(15, 12), amountMl: 500)
        let store = makeStore([morning, noon])
        store.remove(id: morning.id)
        #expect(store.removeLatestToday()?.id == noon.id)
        #expect(store.todayTotal == 0)
        #expect(store.removeLatestToday() == nil)
    }

    @Test func yesterdayAndMigratedTotalsAreLeftAlone() {
        let store = makeStore([IntakeEvent(date: at(14, 20), amountMl: 250),
                           IntakeEvent(date: at(15, 12), amountMl: 900, isAggregate: true)])
        #expect(store.removeLatestToday() == nil)
    }

    @Test func theRemovalCanBeUndoneInTheApp() {
        let store = makeStore([IntakeEvent(date: at(15, 9), amountMl: 250)])
        store.removeLatestToday()
        #expect(store.undo())
        #expect(store.todayTotal == 250)
    }

    /// La synchro et Santé suivent : pierre tombale et changement émis, comme
    /// une suppression faite à l'écran.
    @Test func theRemovalLeavesATombstoneAndIsAnnounced() throws {
        let noon = IntakeEvent(date: at(15, 12), amountMl: 500)
        let store = makeStore([noon])
        var changes: [HydrationStore.Change] = []
        let subscription = store.changes.sink { changes.append($0) }
        defer { subscription.cancel() }
        store.removeLatestToday()
        #expect(store.log.deletedIDs[noon.id.uuidString] == at(15, 18))
        #expect(changes == [.removed([noon], deletedAt: at(15, 18))])
        // Plus rien à annuler : ni changement ni entrée dans la pile.
        #expect(store.removeLatestToday() == nil)
        #expect(changes.count == 1)
        #expect(store.undo())
        #expect(!store.undo())
    }

    // MARK: Instantané

    private func snapshot(_ current: Double) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: current, targetMl: 2000, unit: "cl", lastUpdated: at(15, 9),
                          weekHistory: [HistoryEntrySnapshot(date: at(14, 0), amountMl: 1500, targetMl: 2000),
                                        HistoryEntrySnapshot(date: at(15, 0), amountMl: current, targetMl: 2000)],
                          drinks: [SnapshotDrink(id: "coffee", name: "Café", symbol: "cup.and.saucer.fill", tintHex: 0, factor: 0.8)])
    }

    @Test func aTapUpdatesTheRingAndTodaysCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: "coffee", now: at(15, 10), calendar: utc))
        #expect(updated.currentMl == 700)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 700])
        #expect(updated.lastUpdated == at(15, 10))
    }

    @Test func aTapAfterMidnightStartsANewCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: nil, now: at(16, 1), calendar: utc))
        #expect(updated.currentMl == 250)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 500, 250])
    }

    /// Deux touches coup sur coup : la seconde part de l'instantané de la première.
    @Test func twoTapsAddUpWithoutASecondCell() throws {
        let first = try #require(snapshot(500).adding(ml: 250, drinkID: nil, now: at(15, 10), calendar: utc))
        let second = try #require(first.adding(ml: 330, drinkID: nil, now: at(15, 10), calendar: utc))
        #expect(second.currentMl == 1080)
        #expect(second.weekHistory.map(\.amountMl) == [1500, 1080])
    }

    /// Ce que le widget montre reste ce que l'app a écrit, hors total et semaine.
    @Test func aTapKeepsTheKeysTheThemeAndTheStreak() throws {
        let before = HydrationSnapshot(currentMl: 500, targetMl: 2000, unit: "oz", lastUpdated: at(15, 9), weekHistory: [],
                                       presetsMl: [330], presets: [.water(330)], drinks: nil,
                                       streak: StreakSnapshot(current: 4, todayRegular: true, paused: false), ringTheme: "sunset")
        let after = try #require(before.adding(ml: 250, drinkID: nil, now: at(16, 1), calendar: utc))
        #expect(after.unit == "oz" && after.ringTheme == "sunset" && after.presetsMl == [330])
        #expect(after.presets == before.presets)
        #expect(after.streak == StreakSnapshot(current: 4, todayRegular: false, paused: false))
    }

    @Test(arguments: [0, -10, 5_001, Double.nan, .infinity])
    func anAbsurdTapIsRefused(_ ml: Double) {
        #expect(snapshot(0).adding(ml: ml, drinkID: nil, now: at(15, 10), calendar: utc) == nil)
        #expect(HydrationSnapshot.maxTapMl == HydrationLimits.single.upperBound)
    }

    // MARK: Gourde

    @Test func aLevelOnAFinishedBottleOpensTheNext() throws {
        let half = try #require(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 750))
        #expect(half.bottle == 2 && half.amountMl == 375)
        let same = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 375, capacityMl: 750))
        #expect(same.bottle == 1 && same.amountMl == 375)
        #expect(Bottle.next(toward: 0.25, bottle: 1, drunkMl: 375, capacityMl: 750) == nil)
    }

    /// Les prises sont arrondies au ml : une gourde de 4 oz (118,29 ml) est
    /// finie à 118 ml, sinon plus aucun niveau n'y ferait rien.
    @Test func aBottleIsFinishedOnceNothingIsLeftToLog() throws {
        for ounces in 4...100 {
            for unit in [AppUnit.oz, .ozUK] {
                let capacity = unit.toMl(Double(ounces))
                let full = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 0, capacityMl: capacity)).amountMl
                #expect(Bottle.isFinished(drunkMl: full, capacityMl: capacity), "\(ounces) \(unit)")
                #expect(!Bottle.isFinished(drunkMl: full * 0.75, capacityMl: capacity))
            }
        }
        let fourOunces = AppUnit.oz.toMl(4)
        #expect(Bottle.isFinished(drunkMl: 118, capacityMl: fourOunces))
        #expect(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 118, capacityMl: fourOunces)?.bottle == 2)
        #expect(!Bottle.isFinished(drunkMl: 0, capacityMl: 0))
    }

    /// Contenance changée en cours de gourde : plus grande, elle se continue,
    /// ou laisse place à une neuve si elle était finie ; plus petite que ce
    /// qui est bu, elle est finie.
    @Test func theCapacityCanChangeUnderABottle() throws {
        #expect(!Bottle.isOutgrown(drunkMl: 500, from: 750, to: 1000))
        let bigger = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 500, capacityMl: 1000))
        #expect(bigger.bottle == 1 && bigger.amountMl == 500)
        // Finie avant d'agrandir : sans gourde neuve, ¼, ½ et ¾ ne feraient rien.
        #expect(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 1000) == nil)
        #expect(Bottle.isOutgrown(drunkMl: 750, from: 750, to: 1000))
        // Encore finie sous la nouvelle contenance : elle le reste, avec « Nouvelle gourde ».
        #expect(!Bottle.isOutgrown(drunkMl: 750, from: 750, to: 500))
        #expect(!Bottle.isOutgrown(drunkMl: 591, from: AppUnit.oz.toMl(20), to: 591))
        #expect(!Bottle.isOutgrown(drunkMl: 750, from: 750, to: 750))
        let smaller = try #require(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 500))
        #expect(smaller.bottle == 2 && smaller.amountMl == 250)
    }

    /// Seules comptent les prises notées quand la contenance a changé, celle
    /// de cet instant comprise.
    @Test func aCapacityChangeIsJudgedAtItsDate() {
        let intakes = [IntakeEvent(date: at(15, 9), amountMl: 500, bottle: 1),
                       IntakeEvent(date: at(15, 11), amountMl: 400, bottle: 1)]
        #expect(!Bottle.isOutgrown(intakes: intakes, changedAt: at(15, 10), from: 750, to: 1000))
        #expect(Bottle.isOutgrown(intakes: intakes, changedAt: at(15, 11), from: 750, to: 1000))
        #expect(!Bottle.isOutgrown(intakes: intakes, changedAt: at(15, 8), from: 750, to: 1000))
    }

    @Test func theBottleNumberFollowsTheJournal() {
        let events = [IntakeEvent(date: at(15, 9), amountMl: 750, bottle: 1),
                      IntakeEvent(date: at(15, 11), amountMl: 200, bottle: 3),
                      IntakeEvent(date: at(14, 11), amountMl: 200, bottle: 7)]
        #expect(Bottle.current(stored: 1, events: events, on: at(15, 12), calendar: utc) == 3)
        #expect(Bottle.current(stored: 4, events: events, on: at(15, 12), calendar: utc) == 4)
        #expect(Bottle.current(stored: 1, events: [], on: at(15, 12), calendar: utc) == 1)
        // Passé minuit, les gourdes d'hier ne comptent plus.
        #expect(Bottle.current(stored: 1, events: events, on: at(16, 0), calendar: utc) == 1)
    }

    // MARK: Plaque « Boisson supprimée »

    /// Siri retire une autre prise pendant que la plaque est affichée :
    /// `undo()` rendrait celle de Siri. Un ajout la périme aussi.
    @Test func theDeletionPlateGoesAwayWhenTheLogMoves() {
        let morning = IntakeEvent(date: at(15, 9), amountMl: 250)
        let store = makeStore([morning, IntakeEvent(date: at(15, 12), amountMl: 500)])
        store.remove(id: morning.id)
        let plate = DeletionPlateCheck(eventCount: store.log.events.count)
        #expect(plate.stillOffers(eventCount: store.log.events.count))
        store.removeLatestToday()
        #expect(!plate.stillOffers(eventCount: store.log.events.count))
        store.undo()
        store.add(amountMl: 330, goalMl: 2000)
        #expect(!plate.stillOffers(eventCount: store.log.events.count))
    }

    // MARK: Réponses

    /// 2 L et 400 ml de bonus, objectif mis à 2,5 L : celui du jour passe à
    /// 2,9 L, il ne « reste » pas.
    @Test func theGoalAnswerStatesTodaysGoalWithoutSayingItStays() {
        let answer = IntentDialog.goalSet(defaultMl: 2500, todayMl: 2900) { "<\(Int($0))>" }
        #expect(answer.contains("<2500>") && answer.contains("<2900>"))
        #expect(answer == String(format: String(localized: "Daily goal set to %1$@. Today's goal is %2$@."), "<2500>", "<2900>"))
        #expect(!IntentDialog.goalSet(defaultMl: 2500, todayMl: 2500) { "<\(Int($0))>" }.contains(". <"))
        #expect(IntentDialog.goalSet(defaultMl: 2500, todayMl: 2500) { "<\(Int($0))>" }
                == String(format: String(localized: "Daily goal set to %@."), "<2500>"))
    }

    @Test func theUndoAnswerNamesTheRemovedAmountThenTheTotal() {
        let answer = IntentDialog.removed(ml: 250, summary: "TOTAL") { "<\(Int($0))>" }
        #expect(answer.contains("<250>") && answer.hasSuffix(" TOTAL"))
    }

    /// « Ajouter à l'objectif » refusé parce que le journal ne se lit pas : dit.
    @Test func aRefusedBonusIsExplained() {
        let unavailable = WorkoutReminder.refusalText(.unavailable)
        #expect(!unavailable.isEmpty && unavailable != WorkoutReminder.refusalText(.newerVersion))
    }

    // MARK: Textes

    /// Le widget dit son refus avec son propre catalogue.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theWidgetRefusalIsTranslatedInItsOwnCatalog() {
        let key = "Invalid or out-of-range amount."
        #expect(String(localized: WidgetTapError.amountOutOfRange.localizedStringResource) == String(localized: "Invalid or out-of-range amount."))
        let strings = SourceCatalog.strings("HydroBarWidget/Localizable.xcstrings")
        for language in SourceCatalog.languages {
            #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(language)")
        }
        #expect(SourceCatalog.source("HydroBarWidget/AddWaterIntent.swift").contains("throw WidgetTapError.amountOutOfRange"))
    }

    /// Raccourcis et Siri affichent un refus sans nos textes : une clé y resterait
    /// en anglais. La ressource ne porte donc que la phrase déjà traduite.
    @Test func refusalsLeaveTheAppAlreadyTranslated() {
        let refusals: [any CustomLocalizedStringResourceConvertible] = [
            HydroBarIntentError.amountOutOfRange, HydroBarIntentError.presetNotFound, HydroBarIntentError.nothingToUndo,
            HydroBarIntentError.daysOffDisabled, HydroBarIntentError.notLogged,
            JournalRefusal.unavailable, JournalRefusal.newerVersion, WidgetTapError.amountOutOfRange,
        ]
        for refusal in refusals {
            #expect(refusal.localizedStringResource.key == "%@")
            #expect(String(localized: refusal.localizedStringResource).count > 5)
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theBonusRefusalIsTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let key = "Today's goal was not changed: HydroBar can't read your log right now. Open HydroBar to try again."
        #expect(SourceCatalog.source("HydroBarCore/WorkoutReminder.swift").contains("\"\(key)\""))
        for language in SourceCatalog.languages {
            #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(language)")
        }
        for text in [key, "Drink removed: %@."] {
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: text, language: "fr") ?? ":"), "\(text)")
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theIntentTextsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let intents = SourceCatalog.source("HydroBarIntents/HydroBarIntents.swift")
        for key in ["Nothing was logged. Open HydroBar to see why.", "Removes the most recent drink logged today in HydroBar.",
                    "Daily goal set to %@.", "Daily goal set to %1$@. Today's goal is %2$@.", "Drink removed: %@."] {
            #expect(intents.contains("\"\(key)\""), "\(key)")
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
        }
    }
}
