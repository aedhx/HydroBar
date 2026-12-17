//
//  ChallengeTextTests.swift
//  HydroBarTests
//
//  Textes des défis (spec Santé § 6.2) : chaque défi a un nom et une règle,
//  le bilan ne parle jamais d'échec, les réussites s'accordent par pluriel.
//

import Testing
import Foundation
@testable import HydroBar

@Test func challengeTextNamesEveryChallenge() {
    let names = Set(ChallengeID.allCases.map(ChallengeText.name))
    #expect(names.count == ChallengeID.allCases.count)
    #expect(ChallengeID.allCases.allSatisfy { !ChallengeText.rule($0).isEmpty })
    // Indépendant de la langue du Mac hôte (les tests tournent aussi en français).
    #expect(ChallengeText.successCount(0) == nil)
    #expect(ChallengeText.successCount(1) != nil)
    #expect(ChallengeText.successCount(2)?.contains("2") == true)
    #expect(ChallengeText.successCount(1) != ChallengeText.successCount(2)?.replacingOccurrences(of: "2", with: "1"))
}

@Test func challengeTextSummaryNeverSaysFailure() {
    // Indépendant de la langue du Mac hôte : on compare les clés entre elles.
    let texts = (0...7).map { ChallengeText.summary(validated: $0) }
    #expect(Set(texts).count == 8)
    #expect(texts[6].contains("6") && texts[4].contains("4") && texts[1].contains("1"))
    // 5 et plus : la clé « réussi » ; 2 à 4 : la clé « une autre semaine ».
    #expect(texts[5].replacingOccurrences(of: "5", with: "6") == texts[6])
    #expect(texts[4].replacingOccurrences(of: "4", with: "5") != texts[5])
    #expect(texts[3].replacingOccurrences(of: "3", with: "4") == texts[4])
    #expect(texts.allSatisfy { !$0.localizedCaseInsensitiveContains("fail") && !$0.localizedCaseInsensitiveContains("échec") })
}

@Test func challengeTextScheduledSaysItStartsTomorrow() {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let scheduled = ChallengeProgress(id: .wakeGlass, start: start,
                                      days: Array(repeating: .future, count: Challenge.length), phase: .scheduled)
    // Ni « Jour 1 sur 7 » ni un bilan : la clé « commence demain ».
    #expect(ChallengeText.status(scheduled) == ChallengeText.startsTomorrow)
    #expect(ChallengeText.status(scheduled) != ChallengeText.summary(validated: 0))
    #expect(!ChallengeText.status(scheduled).contains("1"))
    let spoken = ChallengeText.accessibility(scheduled)
    #expect(spoken.contains(ChallengeText.name(.wakeGlass)) && spoken.contains(ChallengeText.startsTomorrow))
}

@Test func challengeTextGroupsRulesAndTheAlcoholHint() {
    #expect(Set([ChallengeText.rhythmGroup, ChallengeText.drinksGroup]).count == 2)
    // Cinq règles distinctes pour les défis sur ce qu'on boit ; le plafond est écrit.
    #expect(Set(ChallengeID.drinks.map(ChallengeText.rule)).count == ChallengeID.drinks.count)
    #expect(ChallengeText.rule(.coffeeCap).contains(String(Challenge.caffeineCap)))
    // L'indice nomme l'interrupteur tel que l'éditeur l'affiche, dans toutes les langues.
    #expect(ChallengeText.alcoholTagHint.contains(DrinkTraitText.name(.alcoholic)))
}

@Test func challengeTextMarginShowsOnlyWhileRunning() {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    func progress(missed: Int, phase: ChallengePhase) -> ChallengeProgress {
        let days = (0..<Challenge.length).map { $0 < missed ? ChallengeDayState.missed : .future }
        return ChallengeProgress(id: .wakeGlass, start: start, days: days, phase: phase)
    }
    #expect(ChallengeText.margin(progress(missed: 0, phase: .scheduled)) == nil)
    #expect(ChallengeText.margin(progress(missed: 0, phase: .summary)) == nil)
    // Indépendant de la langue du Mac hôte : quatre textes distincts, le
    // nombre de jours de marge dans les deux premiers.
    let texts = (0...3).compactMap { ChallengeText.margin(progress(missed: $0, phase: .running(dayIndex: 4))) }
    #expect(texts.count == 4)
    #expect(Set(texts).count == 4)
    #expect(texts[0].contains("2"))
    #expect(!texts[1].contains("2"))
    #expect(texts.allSatisfy { !$0.localizedCaseInsensitiveContains("fail") && !$0.localizedCaseInsensitiveContains("échec") })
}
