//
//  CoachPlateStateTests.swift
//  HydroBarTests
//
//  La plaque du coach : le conseil, puis « En faire une habitude ? » une
//  seule fois ; et le brouillon du déclic.
//

import Foundation
import Testing
@testable import HydroBar

private let dip = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
private let coffee = CoachAdvice(detail: .coffee, amountMl: nil)
private let weakDay = CoachAdvice(detail: .weakDay(weekday: 4), amountMl: 200)

private let now = Date(timeIntervalSince1970: 1_800_000_000)

private func glass() -> IntakeEvent { IntakeEvent(date: Date(timeIntervalSince1970: 1_800_000_000), amountMl: 200) }

@Suite struct CoachPlateStateTests {
    private func showing(_ advice: CoachAdvice) -> CoachPlateState {
        var state = CoachPlateState()
        state.update(advice: advice, todayEvents: [], canOfferCue: true)
        return state
    }

    @Test func itShowsTheAdviceOfTheMoment() {
        var state = showing(dip)
        #expect(state.content == .advice(dip))
        state.update(advice: nil, todayEvents: [], canOfferCue: true)
        #expect(state.content == nil)
    }

    @Test func anAcceptedDipOffersTheCueOnce() {
        let event = glass()
        var state = showing(dip)
        state.accepted(dip, event: event, canOfferCue: true, at: now)
        #expect(state.content == .cueOffer)
        // Elle reste à la minute suivante, même si un autre conseil arrive.
        state.update(advice: coffee, todayEvents: [event], canOfferCue: true)
        #expect(state.content == .cueOffer)
        state.closeCueOffer()
        #expect(state.content == nil)
        state.update(advice: nil, todayEvents: [event], canOfferCue: true)
        #expect(state.content == nil)
    }

    /// « Compris », ✕, « Non merci » : un second toucher ne tombe sur aucune
    /// autre plaque. L'emplacement reste vide jusqu'au prochain retour.
    @Test func nothingTakesThePlaceOfAnAnsweredAdvice() {
        let others: Set<TodayPlate> = [.goalBonus, .usageReason, .presetSuggestion]
        #expect(showing(dip).candidates(among: others) == others.union([.coach]))
        #expect(CoachPlateState().candidates(among: others) == others)

        let event = glass()
        var understood = showing(coffee), dismissed = showing(dip), declined = showing(dip), offered = showing(dip)
        understood.accepted(coffee, event: nil, canOfferCue: true, at: now)
        dismissed.dismissed()
        declined.accepted(dip, event: event, canOfferCue: true, at: now)
        declined.closeCueOffer()
        for var state in [understood, dismissed, declined] {
            state.update(advice: weakDay, todayEvents: [event], canOfferCue: true)
            #expect(state.content == nil)
            #expect(state.candidates(among: others).isEmpty)
            state.opened()
            #expect(state.content == .advice(weakDay))
            #expect(state.candidates(among: others) == others.union([.coach]))
        }
        // La question sur l'habitude suit le geste : elle seule peut venir, et
        // un second toucher sur « Boire », refusé, ne la retire pas.
        offered.accepted(dip, event: event, canOfferCue: true, at: now)
        offered.dismissed()
        #expect(offered.content == .cueOffer)
        #expect(offered.candidates(among: others) == [.coach])
        offered.opened()
        #expect(offered.content == .cueOffer)
    }

    @Test func otherAdviceOffersNoCue() {
        for (advice, event) in [(coffee, nil), (weakDay, glass())] {
            var state = showing(advice)
            state.accepted(advice, event: event, canOfferCue: true, at: now)
            #expect(state.content == nil)
        }
        // Un déclic déjà choisi, ou une prise que le journal a refusée.
        var chosen = showing(dip), refused = showing(dip)
        chosen.accepted(dip, event: glass(), canOfferCue: false, at: now)
        refused.accepted(dip, event: nil, canOfferCue: true, at: now)
        #expect(chosen.content == nil)
        #expect(refused.content == nil)
    }

    /// L'éditeur part de l'heure du verre ; un double toucher sur « Boire » ne l'ouvre pas.
    @Test func theOfferKnowsItsDrinkAndIgnoresADoubleTap() {
        let event = glass()
        var state = showing(dip)
        #expect(state.offeredDrinkDate == nil)
        state.accepted(dip, event: event, canOfferCue: true, at: now)
        #expect(state.offeredDrinkDate == event.date)
        #expect(!state.acceptsCueTap(at: now))
        #expect(!state.acceptsCueTap(at: now.addingTimeInterval(0.4)))
        #expect(state.acceptsCueTap(at: now.addingTimeInterval(1)))
        // L'horloge reculée ne bloque pas le bouton.
        #expect(state.acceptsCueTap(at: now.addingTimeInterval(-60)))
        state.closeCueOffer()
        #expect(state.offeredDrinkDate == nil)
        #expect(!state.acceptsCueTap(at: now.addingTimeInterval(1)))
    }

    @Test func theOfferLeavesWithItsDrink() {
        let event = glass()
        var undone = showing(dip), set = showing(dip)
        undone.accepted(dip, event: event, canOfferCue: true, at: now)
        undone.update(advice: nil, todayEvents: [glass()], canOfferCue: true)
        #expect(undone.content == nil)
        // Choisi entre-temps sur l'autre appareil, ou coach éteint.
        set.accepted(dip, event: event, canOfferCue: true, at: now)
        set.update(advice: nil, todayEvents: [event], canOfferCue: false)
        #expect(set.content == nil)
    }
}

@Suite struct HabitCueDraftTests {
    private let paris: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        paris.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: hour, minute: minute))!
    }

    private func draft(_ original: HabitCue? = nil, near: Date? = nil) -> HabitCueDraft {
        HabitCueDraft(original: original, near: near, startHour: 8, endHour: 22, calendar: paris)
    }

    /// Dans les heures actives, jamais dans les deux dernières.
    @Test(arguments: [(8, 22), (6, 20), (10, 24), (0, 24), (9, 11), (20, 21), (0, 1), (5, 13)])
    func theSuggestedHourStaysInTheActiveHours(start: Int, end: Int) {
        for moment in HabitCue.Moment.allCases {
            let minute = HabitCueDraft.suggestedMinute(for: moment, startHour: start, endHour: end)
            #expect(minute >= start * 60, "\(moment)")
            #expect(minute <= max(start * 60, (end - 2) * 60), "\(moment)")
            #expect((0..<1440).contains(minute))
        }
    }

    /// « Autre moment » reçu d'un autre appareil : son texte est resté là-bas.
    @Test func aCueReceivedWithoutItsWordsAsksForThem() {
        func custom(_ text: String?) -> HabitCue { HabitCue(moment: .custom, text: text, minuteOfDay: 900, startDay: "2026-12-20") }
        var received = draft(custom(nil))
        #expect(received.lacksReceivedWords)
        #expect(received.cue(now: at(10), calendar: paris) == nil)
        received.text = "  . "
        #expect(received.lacksReceivedWords)
        received.text = "je nourris le chat"
        #expect(!received.lacksReceivedWords)
        #expect(received.cue(now: at(10), calendar: paris) != nil)
        received.text = ""
        received.choose(.dinner)
        #expect(!received.lacksReceivedWords)
        // Écrit ici, ou jamais écrit : la note ordinaire suffit.
        #expect(!draft(custom("je lis")).lacksReceivedWords)
        var fresh = draft()
        fresh.choose(.custom)
        #expect(!fresh.lacksReceivedWords)
    }

    @Test func choosingAMomentSuggestsItsHour() {
        var draft = draft()
        #expect(draft.moment == .wakeUp)
        #expect(draft.minuteOfDay == 8 * 60)
        draft.choose(.afterLunch)
        #expect(draft.minuteOfDay == HabitCueDraft.suggestedMinute(for: .afterLunch, startHour: 8, endHour: 22))
        #expect(draft.minuteOfDay > 12 * 60 && draft.minuteOfDay < 15 * 60)
        // Le même moment retouché garde l'heure réglée à la main.
        draft.minuteOfDay = 14 * 60 + 5
        draft.choose(.afterLunch)
        #expect(draft.minuteOfDay == 14 * 60 + 5)
    }

    /// Après un creux accepté : l'heure du verre, au quart d'heure, et le moment le plus proche.
    @Test func theOfferKeepsTheHourOfTheGlass() {
        var offered = draft(near: at(14, 8))
        #expect(offered.moment == .afterLunch)
        #expect(offered.minuteOfDay == 14 * 60 + 15)
        offered.choose(.backHome)
        #expect(offered.moment == .backHome)
        #expect(offered.minuteOfDay == 14 * 60 + 15)
        #expect(draft(near: at(8, 7)).minuteOfDay == 8 * 60)
        #expect(draft(near: at(8, 7)).moment == .wakeUp)
        // Reste dans la journée.
        #expect(draft(near: at(23, 58)).minuteOfDay == 23 * 60 + 45)
    }

    /// Un déclic déjà choisi s'ouvre tel quel, et ses moments proposent leur heure.
    @Test func anExistingCueIgnoresTheGlass() {
        var draft = draft(HabitCue(moment: .dinner, text: nil, minuteOfDay: 1200, startDay: "2026-12-01"), near: at(14))
        #expect(draft.moment == .dinner)
        #expect(draft.minuteOfDay == 1200)
        draft.choose(.wakeUp)
        #expect(draft.minuteOfDay == 8 * 60)
    }

    @Test func theCountStartsTomorrowOnceTheHourIsPast() {
        var draft = draft()
        draft.minuteOfDay = 8 * 60
        #expect(draft.cue(now: at(7), calendar: paris)?.startDay == "2026-12-23")
        #expect(draft.cue(now: at(8, 59), calendar: paris)?.startDay == "2026-12-23")
        #expect(draft.cue(now: at(9), calendar: paris)?.startDay == "2026-12-24")
    }

    @Test func otherNeedsWords() {
        var draft = draft()
        draft.choose(.custom)
        draft.text = "   "
        #expect(draft.cue(now: at(7), calendar: paris) == nil)
        draft.text = " je nourris le chat "
        #expect(draft.cue(now: at(7), calendar: paris)?.text == "je nourris le chat")
        // Un autre moment n'emporte pas le texte.
        draft.choose(.dinner)
        #expect(draft.cue(now: at(7), calendar: paris)?.text == nil)
    }

    /// Le sélecteur d'heure ne change que l'heure de l'horloge.
    @Test func theClockTimeReadsAndWritesTheHour() {
        var draft = draft()
        draft.setClockTime(at(17, 40), calendar: paris)
        #expect(draft.minuteOfDay == 17 * 60 + 40)
        let shown = paris.dateComponents([.hour, .minute], from: draft.clockTime(calendar: paris))
        #expect(shown.hour == 17 && shown.minute == 40)
        // Un jour sans changement d'heure : 02:30 existe toujours.
        draft.minuteOfDay = 150
        #expect(paris.dateComponents([.hour, .minute], from: draft.clockTime(calendar: paris)).hour == 2)
    }

    /// Le texte libre s'arrête à la limite, pendant la saisie.
    @Test func theWordsStopAtTheLimit() {
        var draft = draft()
        draft.text = String(repeating: "a", count: HabitCue.maxTextLength + 5)
        draft.limitText()
        #expect(draft.text.count == HabitCue.maxTextLength)
        draft.text = "je lis"
        draft.limitText()
        #expect(draft.text == "je lis")
    }

    /// Même moment, à une demi-heure près : le compte continue. Sinon il repart.
    @Test func editingKeepsTheCountWithinHalfAnHour() {
        let original = HabitCue(moment: .custom, text: "je lis", minuteOfDay: 600, startDay: "2026-12-01")
        var draft = draft(original)
        #expect(draft.moment == .custom)
        #expect(draft.text == "je lis")
        #expect(draft.minuteOfDay == 600)
        draft.text = "je lis le journal"
        #expect(draft.cue(now: at(7), calendar: paris)?.startDay == "2026-12-01")
        for (minute, day) in [(570, "2026-12-01"), (630, "2026-12-01"), (569, "2026-12-23"), (631, "2026-12-23")] {
            draft.minuteOfDay = minute
            #expect(draft.cue(now: at(7), calendar: paris)?.startDay == day, "\(minute)")
        }
        draft.choose(.dinner)
        draft.minuteOfDay = 600
        #expect(draft.cue(now: at(7), calendar: paris)?.startDay == "2026-12-23")
    }
}
