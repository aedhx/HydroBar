//
//  AssistantAnswerTests.swift
//  HydroBarTests
//
//  L'écran « Demander » : les trois suggestions, ce que montre chaque réponse,
//  et ses phrases dans les 9 langues.
//

import Foundation
import Testing
@testable import HydroBar

private typealias Situation = AssistantSuggestion.Situation

@Suite struct AssistantSuggestionTests {
    @Test func theSituationChoosesTheThreeSuggestions() {
        for (situation, expected) in [
            (Situation(hour: 9, todayIsEmpty: true), [AssistantSuggestion.drink, .figure(.yesterday), .card(.needs)]),
            (Situation(hour: 15), [.figure(.remaining), .drink, .figure(.yesterday)]),
            (Situation(hour: 15, hasCaffeine: true), [.card(.coffeeSleep), .figure(.remaining), .drink]),
            (Situation(hour: 9, hasCaffeine: true), [.card(.caffeineLimit), .drink, .figure(.yesterday)]),
            (Situation(hour: 21), [.card(.beforeBed), .drink, .figure(.yesterday)]),
            (Situation(hour: 15, goalIsReached: true), [.drink, .figure(.yesterday), .card(.needs)]),
            (Situation(hour: 9, todayIsEmpty: true, hasYesterday: false), [.drink, .card(.needs), .card(.thirst)]),
        ] {
            #expect(AssistantSuggestion.list(for: situation) == expected, "\(situation)")
        }
    }

    /// Toutes les situations : trois, différentes, et rien que l'app refuserait ensuite.
    @Test func everySituationHasThreeAllowedSuggestions() {
        for hour in 0..<24 {
            for bits in 0..<64 {
                func has(_ bit: Int) -> Bool { bits & (1 << bit) != 0 }
                let situation = Situation(hour: hour, todayIsEmpty: has(0), hasYesterday: has(1), hasCaffeine: has(2), goalIsReached: has(3),
                                          isFollowedUp: has(4), isReadOnly: has(5))
                let list = AssistantSuggestion.list(for: situation)
                #expect(list.count == 3 && Set(list).count == 3, "\(situation)")
                if situation.isReadOnly { #expect(!list.contains(.drink)) }
                if situation.goalIsReached || situation.todayIsEmpty || hour >= 20 { #expect(!list.contains(.figure(.remaining))) }
                guard situation.isFollowedUp else { continue }
                #expect(!list.contains(.figure(.remaining)))
                #expect(!list.contains { if case .card = $0 { true } else { false } }, "\(situation)")
            }
        }
    }

    /// Une suggestion touchée est posée telle quelle : chaque traduction doit
    /// être comprise, dans sa langue.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func everySuggestionIsUnderstoodInEveryLanguage() throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let phrases: [(String, FigureQuestion?)] = [
            ("I drank a glass of water", nil), ("How much is left today?", .remaining), ("How much did I drink yesterday?", .yesterday),
            ("How much did I drink this week?", .week), ("How much caffeine today?", .caffeine), ("What is my goal?", .goal),
            ("How much did I drink today?", .today),
        ]
        for language in ["en"] + SourceCatalog.languages {
            let parser = DrinkPhraseParser(language: language, customDrinks: [], presets: [], now: Date(timeIntervalSince1970: 1_798_043_400),
                                           calendar: .current, locale: Locale(identifier: language))
            let context = Assistant.Context(language: language, region: "", parser: parser, isMedical: false, suggestionsOff: false, isReadOnly: false)
            func phrase(_ key: String) throws -> String {
                language == "en" ? key : try #require(SourceCatalog.value(strings, key: key, language: language), "\(key) [\(language)]")
            }
            for (key, figure) in phrases {
                let text = try phrase(key), reply = Assistant.reply(to: text, context: context)
                if let figure {
                    #expect(reply == .figure(figure), "\(text) [\(language)]")
                } else if case .intake(let proposal) = reply {
                    #expect(proposal.drinkID == "water" && proposal.isEstimated, "\(text) [\(language)]")
                } else {
                    Issue.record("\(text) [\(language)] : \(reply)")
                }
            }
            for id in [KnowledgeCard.ID.needs, .thirst, .tooMuch, .caffeineLimit, .coffeeSleep, .beforeBed] {
                let text = try phrase(#require(KnowledgeCard.card(id)).titleKey)
                guard case .cards(let ids) = Assistant.reply(to: text, context: context) else { Issue.record("\(text) [\(language)]"); continue }
                #expect(ids.first == id, "\(text) [\(language)]")
            }
        }
    }
}

@Suite struct AssistantAnswerTests {
    private static func figures(averageDays: Int = 7, streakDays: Int = 4, caffeineMg: Int? = 160, goalIsReached: Bool = false) -> AssistantFigures {
        AssistantFigures(today: "T", goal: "G", remaining: "R", yesterday: "Y", goalIsReached: goalIsReached, weekTotal: "W", dailyAverage: "A",
                         averageDays: averageDays, streakDays: streakDays, caffeineMg: caffeineMg)
    }

    private func answer(_ reply: AssistantReply) -> AssistantAnswer {
        AssistantAnswer(reply, unit: .cl) { Self.figures() }
    }

    @Test func aProposalIsShownAsUnderstood() {
        let date = Date(timeIntervalSince1970: 1_798_043_400)
        let shown = answer(.intake(.init(ml: 250, drinkID: "coffee", date: date, isEstimated: true)))
        #expect(shown == .intake(drinkID: "coffee", ml: 250, date: date, isEstimated: true))
        // Quantité inconnue : à choisir, jamais devinée.
        #expect(answer(.needsAmount(drinkID: "tea", date: date)) == .intake(drinkID: "tea", ml: nil, date: date, isEstimated: false))
    }

    @Test func nothingFoundOpensTheTopics() {
        #expect(answer(.nothingFound) == .topics)
        #expect(answer(.cards([.thirst, .heat])) == .cards([.thirst, .heat]))
    }

    /// Les chiffres relisent 14 jours du journal : seulement s'ils sont demandés.
    @Test func theJournalIsReadForAFigureOnly() {
        var reads = 0
        for reply: AssistantReply in [.emergency(number: nil), .distress(number: nil), .askYourDoctor, .nothingFound, .amountOutOfRange, .cards([.needs])] {
            _ = AssistantAnswer(reply, unit: .cl) { reads += 1; return Self.figures() }
        }
        #expect(reads == 0)
        _ = AssistantAnswer(.figure(.today), unit: .cl) { reads += 1; return Self.figures() }
        #expect(reads == 1)
    }

    @Test func aFigureSentenceShowsItsOwnFigure() {
        for (figure, shown) in [(FigureQuestion.today, ["T"]), (.remaining, ["R", "G"]), (.yesterday, ["Y"]), (.week, ["7", "W"]),
                                (.average, ["7", "A"]), (.goal, ["G"]), (.streak, ["4"]), (.caffeine, ["160"])] {
            let text = AssistantAnswerText.sentence(figure, Self.figures())
            for value in shown { #expect(text.contains(value), "\(figure) : \(text)") }
            #expect(!text.contains("%"), "\(text)")
        }
    }

    @Test func anAbsentFigureIsSaidWithoutAZero() {
        let empty = Self.figures(averageDays: 0, streakDays: 0, caffeineMg: nil, goalIsReached: true)
        for figure in [FigureQuestion.average, .streak, .caffeine] {
            #expect(!AssistantAnswerText.sentence(figure, empty).contains("0"), "\(figure)")
        }
        #expect(!AssistantAnswerText.sentence(.remaining, empty).contains("R"))
    }

    @Test func theEmergencyNumberOpensThePhone() {
        #expect(AssistantAnswerText.phoneURL(number: "112")?.absoluteString == "tel:112")
        #expect(AssistantAnswerText.phoneURL(number: nil) == nil)
        #expect(AssistantAnswerText.emergencyLine(number: "112").contains("112"))
        #expect(!AssistantAnswerText.emergencyLine(number: nil).contains("%"))
        #expect(answer(.emergency(number: "112")) == .emergency(.medical, number: "112"))
        #expect(answer(.distress(number: "112")) == .emergency(.distress, number: "112"))
        #expect(AssistantAnswerText.emergencyMessage(.distress) != AssistantAnswerText.emergencyMessage(.medical))
        // Aucun numéro d'écoute écrit dans le texte : seul celui de l'app, vérifié.
        let digits = AssistantAnswerText.emergencyMessage(.distress).filter { $0.isNumber }
        #expect(digits.isEmpty)
        // Malaise : le numéro d'abord. Détresse : les mots d'abord.
        #expect(AssistantAnswerText.announcement(.emergency(.medical, number: "112")).hasPrefix(AssistantAnswerText.emergencyCall(number: "112")))
        #expect(AssistantAnswerText.announcement(.emergency(.distress, number: "112")).hasPrefix(AssistantAnswerText.emergencyMessage(.distress)))
    }

    /// Ce qu'on valide s'entend : la boisson, la quantité et l'heure, puis la question.
    @Test func aDrinkIsAnnouncedWithItsAmountAndTime() {
        let manager = HydrationManager.shared
        let date = Date(timeIntervalSince1970: 1_798_043_400), time = date.formatted(date: .omitted, time: .shortened)
        let coffee = manager.drinkName(manager.drink(withID: "coffee"))
        let text = AssistantAnswerText.announcement(.intake(drinkID: "coffee", ml: 250, date: date, isEstimated: false), manager: manager)
        #expect(text.hasPrefix(coffee) && text.contains(manager.displayValue(for: 250)) && text.contains(time), "\(text)")
        #expect(text.contains(AssistantAnswerText.checkTitle))
        // Sans quantité, elle n'est pas inventée.
        let missing = AssistantAnswerText.announcement(.intake(drinkID: "coffee", ml: nil, date: date, isEstimated: false), manager: manager)
        #expect(missing.hasPrefix(coffee) && missing.contains(AssistantAnswerText.amountTitle), "\(missing)")
    }

    /// La caféine cite sa source, à l'écran comme à VoiceOver ; un chiffre du journal n'en a pas besoin.
    @Test func caffeineCitesItsSource() {
        let answer = { (figure: FigureQuestion, figures: AssistantFigures) in AssistantAnswer(.figure(figure), unit: .cl) { figures } }
        let caffeine = answer(.caffeine, Self.figures())
        #expect(caffeine == .sentence(AssistantAnswerText.sentence(.caffeine, Self.figures()), source: .caffeineLimit))
        #expect(AssistantAnswerText.announcement(caffeine).contains("EFSA"))
        for figure in FigureQuestion.allCases where figure != .caffeine {
            #expect(answer(figure, Self.figures()) == .sentence(AssistantAnswerText.sentence(figure, Self.figures())))
        }
    }

    // MARK: Textes

    /// Tous les textes de l'écran, traduits et ponctués, sans jamais parler d'intelligence artificielle.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func everyTextIsTranslated() throws {
        let source = SourceCatalog.source("HydroBarUI/AssistantAnswerText.swift")
        let keys = source.matches(of: /String\(localized: "([^"]+)"/).map { String($0.1) }
        #expect(keys.count > 30)
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in keys {
            for language in SourceCatalog.languages {
                let texts = Self.values(strings, key: key, language: language)
                #expect(!texts.isEmpty, "\(key) [\(language)]")
                for text in texts {
                    #expect(text.matches(of: /%(1\$|2\$)?(@|lld)/).count == key.matches(of: /%(1\$|2\$)?(@|lld)/).count, "\(text)")
                    if language == "fr" { #expect(SourceCatalog.hasFrenchSpacing(text) && !text.contains("’"), "\(text)") }
                    for banned in ["intelligence", "Intelligenz", "inteligencia", "人工知能", "人工智能", "AI ", "rattrap", "il faut"] {
                        #expect(!text.contains(banned), "\(text)")
                    }
                }
            }
        }
    }

    /// La période se lit dans la phrase, dans chaque langue.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func everyFigureNamesItsPeriod() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let today = ["de": "heute", "es": "hoy", "fr": "aujourd'hui", "it": "oggi", "ja": "今日", "nl": "vandaag", "pt": "hoje", "zh-Hans": "今天"]
        for (key, words) in [
            ("Today, your log adds up to %@.", today), ("Today, %1$@ to go to reach your goal of %2$@.", today), ("Today, your goal is %@.", today),
            ("Your goal of %@ is reached today.", today), ("Today, about %@ mg of caffeine.", today), ("No drink with caffeine logged today.", today),
            ("Yesterday, your log adds up to %@.", ["de": "gestern", "es": "ayer", "fr": "hier", "it": "ieri", "ja": "昨日", "nl": "gisteren",
                                                    "pt": "ontem", "zh-Hans": "昨天"]),
            ("Over the last 7 days, your log adds up to %@.", today.mapValues { _ in "7" }),
            ("Nothing logged over the last 7 days.", today.mapValues { _ in "7" }),
        ] {
            for (language, word) in words {
                for text in Self.values(strings, key: key, language: language) {
                    #expect(text.lowercased().contains(word), "\(text) [\(language)]")
                }
            }
        }
    }

    /// La question n'est gardée nulle part : ni réglage, ni journal technique, ni état de scène.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func nothingIsKept() {
        for file in ["HydroBariOS/AssistantSheet.swift", "HydroBarUI/AssistantAnswerView.swift", "HydroBarUI/AssistantAnswerText.swift",
                     "HydroBariOS/TodayView+Assistant.swift", "HydroBarCore/AssistantSuggestion.swift", "HydroBarUI/AssistantAsking.swift",
                     "HydroBar/AssistantPanelMac.swift", "HydroBar/AssistantAnswerMac.swift"] {
            let source = SourceCatalog.source(file)
            #expect(!source.isEmpty, "\(file)")
            for word in ["SceneStorage", "Logger(", "os_log", "print(", "URLSession", ".set("] { #expect(!source.contains(word), "\(file) : \(word)") }
        }
    }

    private static func values(_ strings: [String: Any], key: String, language: String) -> [String] {
        if let value = SourceCatalog.value(strings, key: key, language: language) { return [value] }
        let localizations = (strings[key] as? [String: Any])?["localizations"] as? [String: Any]
        let variations = (localizations?[language] as? [String: Any])?["variations"] as? [String: Any]
        let plural = variations?["plural"] as? [String: Any] ?? [:]
        return plural.values.compactMap { (($0 as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String }
    }
}
