//
//  AssistantAnswerText.swift
//  HydroBar
//
//  « Demander » : ce qu'une réponse montre, et ses phrases fixes. Un chiffre
//  nomme toujours sa période. Rien n'est gardé ni journalisé.
//

import Foundation

/// Une réponse prête à afficher.
enum AssistantAnswer: Equatable {
    enum Emergency {
        /// Un malaise : le numéro d'abord.
        case medical
        /// Des idées noires : les mots d'abord.
        case distress
    }

    case emergency(Emergency, number: String?)
    /// `ml` absent : la quantité reste à choisir.
    case intake(drinkID: String, ml: Double?, date: Date, isEstimated: Bool)
    case readOnly
    /// `source` : la fiche dont les sources valent aussi pour ce chiffre.
    case sentence(String, source: KnowledgeCard.ID? = nil)
    /// Dans l'ordre : la première ouverte.
    case cards([KnowledgeCard.ID])
    /// Rien trouvé : la liste des sujets.
    case topics

    /// - Parameter figures: lus seulement pour une question de chiffre (14 jours du journal).
    init(_ reply: AssistantReply, unit: AppUnit, figures: () -> AssistantFigures) {
        switch reply {
        case .emergency(let number): self = .emergency(.medical, number: number)
        case .distress(let number): self = .emergency(.distress, number: number)
        case .intake(let proposal):
            self = .intake(drinkID: proposal.drinkID, ml: proposal.ml, date: proposal.date, isEstimated: proposal.isEstimated)
        case .needsAmount(let drinkID, let date): self = .intake(drinkID: drinkID, ml: nil, date: date, isEstimated: false)
        case .journalReadOnly: self = .readOnly
        case .amountOutOfRange: self = .sentence(AssistantAnswerText.outOfRange(unit: unit))
        case .askYourDoctor: self = .sentence(AssistantAnswerText.askYourDoctor)
        case .medicalModeNeutral: self = .sentence(AssistantAnswerText.neutral)
        case .figure(let figure):
            let figures = figures()
            // Les teneurs du calcul viennent du même avis que la fiche.
            self = .sentence(AssistantAnswerText.sentence(figure, figures),
                             source: figure == .caffeine && figures.caffeineMg != nil ? .caffeineLimit : nil)
        case .cards(let ids): self = .cards(ids)
        case .nothingFound: self = .topics
        }
    }
}

enum AssistantAnswerText {
    static var title: String {
        String(localized: "assistant.title", defaultValue: "Ask",
               comment: "Title of the sheet, and button that opens it: ask a question or log a drink in words")
    }

    static var placeholder: String {
        String(localized: "Your question or a drink", comment: "Ask sheet: placeholder of the text field")
    }

    static var submit: String {
        String(localized: "Get the Answer", comment: "Ask sheet: VoiceOver label of the arrow button in the text field")
    }

    static var clear: String {
        String(localized: "Clear the Question", comment: "Ask sheet: VoiceOver label of the button that empties the text field")
    }

    static var privacy: String {
        #if os(macOS)
        String(localized: "Your question stays on your Mac.", comment: "Ask field on the Mac: under the text field; the question is neither kept nor sent")
        #else
        String(localized: "Your question stays on your iPhone.", comment: "Ask sheet: under the text field; the question is neither kept nor sent")
        #endif
    }

    static var firstNotice: String {
        String(localized: "Answers may contain mistakes. They are not medical advice.", comment: "Ask sheet: shown the first time it opens")
    }

    // MARK: Suggestions

    static func suggestion(_ suggestion: AssistantSuggestion) -> String {
        switch suggestion {
        case .drink: String(localized: "I drank a glass of water", comment: "Ask sheet: suggested sentence, sent as is; must be understood as a drink to log")
        case .card(let id): KnowledgeCard.card(id)?.title ?? ""
        case .figure(let figure): question(figure)
        }
    }

    private static func question(_ figure: FigureQuestion) -> String {
        switch figure {
        case .remaining: String(localized: "How much is left today?", comment: "Ask sheet: suggested question, sent as is")
        case .yesterday: String(localized: "How much did I drink yesterday?", comment: "Ask sheet: suggested question, sent as is")
        case .week: String(localized: "How much did I drink this week?", comment: "Ask sheet: suggested question, sent as is")
        case .caffeine: String(localized: "How much caffeine today?", comment: "Ask sheet: suggested question, sent as is")
        case .goal: String(localized: "What is my goal?", comment: "Ask sheet: suggested question, sent as is")
        // Ni la moyenne ni la série ne sont proposées.
        case .today, .average, .streak: String(localized: "How much did I drink today?", comment: "Ask sheet: suggested question, sent as is")
        }
    }

    // MARK: Chiffres

    static func sentence(_ figure: FigureQuestion, _ figures: AssistantFigures) -> String {
        switch figure {
        case .today:
            return format(String(localized: "Today, your log adds up to %@.", comment: "Ask sheet: answer; %@ is a volume"), figures.today)
        case .remaining:
            guard !figures.goalIsReached else {
                return format(String(localized: "Your goal of %@ is reached today.", comment: "Ask sheet: answer; %@ is a volume"), figures.goal)
            }
            return format(String(localized: "Today, %1$@ to go to reach your goal of %2$@.", comment: "Ask sheet: answer; both are volumes"),
                          figures.remaining, figures.goal)
        case .yesterday:
            return format(String(localized: "Yesterday, your log adds up to %@.", comment: "Ask sheet: answer; %@ is a volume"), figures.yesterday)
        case .week:
            return format(String(localized: "Over the last 7 days, your log adds up to %@.", comment: "Ask sheet: answer; %@ is a volume"),
                          figures.weekTotal)
        case .average:
            guard figures.averageDays > 0 else {
                return String(localized: "Nothing logged over the last 7 days.", comment: "Ask sheet: answer when there is no average to give")
            }
            return String(format: String(localized: "On average over %1$lld days, your log adds up to %2$@ a day.",
                                         comment: "Ask sheet: answer; a number of days (1 to 7), then a volume"),
                          figures.averageDays, unbroken(figures.dailyAverage))
        case .goal:
            return format(String(localized: "Today, your goal is %@.", comment: "Ask sheet: answer; %@ is a volume"), figures.goal)
        case .streak:
            guard figures.streakDays > 0 else {
                return String(localized: "No streak to date.", comment: "Ask sheet: answer when no streak is running; neutral, never a reproach")
            }
            return String(format: String(localized: "To date, your streak is %lld regular days.",
                                         comment: "Ask sheet: answer; a regular day reaches half of the goal"), figures.streakDays)
        case .caffeine:
            guard let mg = figures.caffeineMg else {
                return String(localized: "No drink with caffeine logged today.", comment: "Ask sheet: answer")
            }
            return format(String(localized: "Today, about %@ mg of caffeine.", comment: "Ask sheet: answer; an estimate from the drinks logged"),
                          mg.formatted())
        }
    }

    // MARK: Autres réponses

    static func outOfRange(unit: AppUnit) -> String {
        format(String(localized: "A drink is logged between %1$@ and %2$@.", comment: "Ask sheet: the amount said is too small or too large; both are volumes"),
               unit.format(ml: HydrationLimits.single.lowerBound), unit.format(ml: HydrationLimits.single.upperBound))
    }

    static var askYourDoctor: String {
        String(localized: "Your doctor is the right person for this question.", comment: "Ask sheet: answer to a medical question")
    }

    /// La raison peut venir d'un autre appareil : elle n'est pas dite ici.
    static var neutral: String {
        String(localized: "HydroBar doesn't answer this question. A health professional can.",
               comment: "Ask sheet: neutral answer when goal suggestions are off; must not hint at a medical reason")
    }

    static var nothingFound: String {
        String(localized: "I don't have an answer to that question.", comment: "Ask sheet: nothing found; the list of topics follows")
    }

    static var topicsTitle: String {
        String(localized: "Here is what I can explain:", comment: "Ask sheet: above the list of topics, after “I don't have an answer to that question.”")
    }

    // MARK: Saisie

    static var checkTitle: String {
        String(localized: "Is this right?", comment: "Ask sheet: title of the card with the drink understood, before it is logged")
    }

    static var amountTitle: String {
        String(localized: "How much was it?", comment: "Ask sheet: title of the card when the amount is missing")
    }

    static func intakeNote(isEstimated: Bool) -> String {
        #if os(macOS)
        if isEstimated {
            return String(localized: "The amount is an estimate. Nothing is logged until you click “Add”.",
                          comment: "Ask field on the Mac: under the title of the card; “Add” is the button")
        }
        return String(localized: "Nothing is logged until you click “Add”.",
                      comment: "Ask field on the Mac: under the title of the card; “Add” is the button")
        #else
        if isEstimated {
            return String(localized: "The amount is an estimate. Nothing is logged until you tap “Add”.",
                          comment: "Ask sheet: under the title of the card; “Add” is the button")
        }
        return String(localized: "Nothing is logged until you tap “Add”.", comment: "Ask sheet: under the title of the card; “Add” is the button")
        #endif
    }

    /// La prise qui vient d'être ajoutée ; `text` : « +20 cl · Café ».
    static func added(_ text: String) -> String {
        String(format: String(localized: "Added: %@",
                              comment: "VoiceOver announcement after adding a drink on Today; %@ is the amount (and drink)"), text)
    }

    // MARK: Urgence

    /// La ligne toujours visible.
    static func emergencyLine(number: String?) -> String {
        guard let number else {
            return String(localized: "Medical emergency? Call your country's emergency number.",
                          comment: "Ask sheet: line always visible, when the number of the country is unknown")
        }
        return format(String(localized: "Medical emergency? Call %@",
                             comment: "Ask sheet: line always visible, touch it to open the phone; %@ is the emergency number"), number)
    }

    static func emergencyCall(number: String?) -> String {
        guard let number else {
            return String(localized: "Call your country's emergency number", comment: "Ask sheet: emergency answer when the number is unknown")
        }
        return format(String(localized: "Call %@", comment: "Ask sheet: large emergency button; %@ is the emergency number"), number)
    }

    static func emergencyMessage(_ kind: AssistantAnswer.Emergency) -> String {
        switch kind {
        case .medical:
            String(localized: "This may be an emergency. HydroBar can't judge it: call, someone will tell you what to do.",
                   comment: "Ask sheet: emergency answer, calm and short, under the number to call")
        case .distress:
            // swiftlint:disable:next line_length
            String(localized: "What you feel matters. You can talk about it now, to someone close or to a doctor. If you are in danger, call: someone answers day and night.",
                   comment: "Ask sheet: answer to dark thoughts, gentle, above the emergency number")
        }
    }

    /// Mac : le numéro se copie, rien ne s'ouvre.
    static var copyNumber: String {
        String(localized: "Copy the Number", comment: "Ask field on the Mac: button next to the emergency number")
    }

    static var numberCopied: String {
        String(localized: "Number Copied", comment: "Ask field on the Mac: the emergency number is now in the clipboard")
    }

    /// Ouvre le téléphone, qui demande confirmation : l'app n'appelle jamais seule.
    static func phoneURL(number: String?) -> URL? {
        number.flatMap { URL(string: "tel:\($0)") }
    }

    /// Ce que VoiceOver annonce quand la réponse arrive.
    static func announcement(_ answer: AssistantAnswer, manager: HydrationManager = .shared) -> String {
        switch answer {
        case .emergency(let kind, let number):
            let parts = [emergencyCall(number: number) + ".", emergencyMessage(kind)]
            return AlsoPageText.joined(kind == .distress ? parts.reversed() : parts)
        case .intake(let drinkID, let ml, let date, let isEstimated):
            // La boisson, la quantité et l'heure comprises : c'est ce qu'on valide.
            let understood = [manager.drinkName(manager.drink(withID: drinkID)), ml.map(manager.displayValue(for:)), moment(date)]
            return AlsoPageText.joined([understood.compactMap(\.self).joined(separator: ", ") + ".", ml == nil ? amountTitle : checkTitle,
                                        intakeNote(isEstimated: isEstimated)])
        case .readOnly: return ReadOnlyNotice.current(manager).map { ReadOnlyNotice.message(isUnavailable: $0.isUnavailable) } ?? ""
        case .sentence(let text, let source):
            return AlsoPageText.joined([text] + (source.flatMap(KnowledgeCard.card)?.sources ?? []).map(KnowledgeCardText.source))
        case .cards(let ids): return ids.first.flatMap(KnowledgeCard.card).map { AlsoPageText.joined([$0.title, $0.answer]) } ?? ""
        case .topics: return AlsoPageText.joined([nothingFound, topicsTitle])
        }
    }

    /// « Aujourd'hui à 09:00 », « hier à 21:00 ».
    static func moment(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter.string(from: date)
    }

    /// « hier », « 20 déc. 2026 ».
    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.doesRelativeDateFormatting = true
        return formatter.string(from: date)
    }

    /// « 200 cl » ne se coupe pas en fin de ligne.
    private static func unbroken(_ amount: String) -> String { amount.replacingOccurrences(of: " ", with: "\u{00A0}") }

    private static func format(_ format: String, _ arguments: String...) -> String {
        String(format: format, arguments: arguments.map(unbroken))
    }
}
