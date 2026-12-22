//
//  UsageReasonTests.swift
//  HydroBarTests
//
//  « Qu'est-ce qui vous amène ? » : effets des raisons, suggestion
//  d'objectif, carte d'Aujourd'hui, stockage et fin de l'accueil.
//

import Foundation
import Testing
@testable import HydroBar

struct UsageReasonTests {
    func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "UsageReasonTests-\(UUID())") ?? .standard
    }

    // MARK: Raisons et effets

    @Test func rawValuesAreStable() {
        // Stockées dans les préférences : ne jamais les renommer.
        #expect(UsageReason.allCases.map(\.rawValue) == ["forget", "habit", "active", "medical", "track"])
    }

    @Test func effectsFollowTheSpecTable() {
        #expect(UsageReason.allCases.filter(\.suggestsReminders) == [.forget, .habit])
        #expect(UsageReason.allCases.filter(\.hidesStreak) == [.track])
        #expect(UsageReason.allCases.filter { !$0.offersWeightSuggestion } == [.medical])
        #expect(UsageReason.allCases.filter { $0.goalSuggestionExtraMl != 0 } == [.active])
        #expect(UsageReason.active.goalSuggestionExtraMl == 500)
    }

    // MARK: Suggestion d'objectif

    @Test(arguments: [UsageReason.forget, .habit, .track])
    func plainReasonsKeepTheWeightRule(reason: UsageReason) {
        #expect(reason.goalSuggestion(forWeightKg: 70) == 2100)
        #expect(reason.goalSuggestion(forWeightKg: 62) == GoalSuggestion.goalMl(forWeightKg: 62))
    }

    @Test func activeAdds500BeforeRounding() {
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 70) == 2600)
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 62) == 2350)   // 1 860 + 500 = 2 360 → 2 350
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 300) == 9500)
    }

    @Test func extraStaysWithinTheGoalBounds() {
        #expect(GoalSuggestion.goalMl(forWeightKg: 300, extraMl: 5_000) == HydrationLimits.goal.upperBound)
        #expect(GoalSuggestion.goalMl(forWeightKg: 70, extraMl: 0) == GoalSuggestion.goalMl(forWeightKg: 70))
    }

    @Test func medicalNeverSuggests() {
        #expect(UsageReason.medical.goalSuggestion(forWeightKg: 70) == nil)
    }

    @Test func implausibleWeightGivesNothing() {
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 5) == nil)
        #expect(UsageReason.forget.goalSuggestion(forWeightKg: .nan) == nil)
        #expect(UsageReason.habit.goalSuggestion(forWeightKg: 900) == nil)
    }

    // MARK: Carte d'Aujourd'hui

    @Test func cardOnlyAfterOnboardingAndWithoutAnswer() {
        #expect(UsageReasonCard.isNeeded(onboardingCompleted: true, reason: nil, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: false, reason: nil, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: .habit, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: nil, asked: true))
    }

    // MARK: Stockage

    @Test func emptyStore() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.reason == nil)
        #expect(!store.asked)
    }

    @Test func roundTrip() {
        let defaults = freshDefaults()
        UsageReasonStore(defaults: defaults).setReason(.active)
        let reread = UsageReasonStore(defaults: defaults)
        #expect(reread.reason == .active)
        #expect(reread.asked)
        #expect(defaults.string(forKey: UsageReasonStore.reasonKey) == "active")
    }

    @Test func unknownRawValueReadsAsNil() {
        let defaults = freshDefaults()
        defaults.set("dehydrated", forKey: UsageReasonStore.reasonKey)
        #expect(UsageReasonStore(defaults: defaults).reason == nil)
    }

    @Test func notSpecifiedClearsTheReasonButStaysAsked() {
        let defaults = freshDefaults()
        let store = UsageReasonStore(defaults: defaults)
        store.setReason(.habit)
        store.setReason(nil)
        #expect(store.reason == nil)
        // Une valeur vide, pas une clé absente : retirée, il n'y aurait rien à envoyer.
        #expect(defaults.string(forKey: UsageReasonStore.reasonKey) == "")
        #expect(store.asked)
    }

    /// « Non précisé » choisi sur un appareil remplace la raison de l'autre,
    /// et n'y fait pas revenir la question.
    @Test func notSpecifiedReachesTheOtherDevice() throws {
        let t0 = Date(timeIntervalSince1970: 1_790_000_000)
        let here = freshDefaults(), there = freshDefaults()
        UsageReasonStore(defaults: here).setReason(.habit)
        UsageReasonStore(defaults: here).setReason(nil)
        let settings = SettingsSyncStore(defaults: here, now: { t0 })
        settings.noteLocalWrite(UsageReasonStore.reasonKey)
        let sent = try #require(settings.syncedValue(forKey: UsageReasonStore.reasonKey))

        there.set("habit", forKey: UsageReasonStore.reasonKey)
        let received = SyncMapper.settingRecord(key: UsageReasonStore.reasonKey, json: sent.json, modifiedAt: sent.modifiedAt)
        let outcome = SyncMerge.apply([received], to: IntakeLog(), settingKeys: SyncedSettings.keys,
                                      localSetting: { SyncedSettings.json(forKey: $0, in: there).map { ($0, t0.addingTimeInterval(-60)) } })
        let update = try #require(outcome.settings.first)
        #expect(SyncedSettings.write(json: update.json, forKey: update.key, to: there))
        let other = UsageReasonStore(defaults: there)
        #expect(other.reason == nil)
        #expect(!UsageReasonGate.isMedical(defaults: there))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: other.reason, asked: other.asked))
    }

    @Test func laterOnlyMarksAsked() {
        let store = UsageReasonStore(defaults: freshDefaults())
        store.markAsked()
        #expect(store.reason == nil)
        #expect(store.asked)
    }

    // MARK: Fin de l'accueil

    @Test(arguments: UsageReason.allCases)
    func finishingRecordsTheReason(reason: UsageReason) {
        let store = UsageReasonStore(defaults: freshDefaults())
        let streakVisible = store.completeOnboarding(with: reason, showStreak: true)
        // Seul `track` masque la série ; les autres raisons n'y touchent pas.
        #expect(streakVisible == (reason != .track))
        #expect(store.reason == reason)
        #expect(store.asked)
    }

    @Test func finishingNeverShowsAHiddenStreak() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.completeOnboarding(with: .habit, showStreak: false) == false)
    }

    @Test func skippingRecordsNoReason() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.completeOnboarding(with: nil, showStreak: true))
        #expect(store.reason == nil)
        #expect(store.asked)
        // « Passer » : la carte ne sera jamais proposée.
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: store.reason, asked: store.asked))
    }
}
