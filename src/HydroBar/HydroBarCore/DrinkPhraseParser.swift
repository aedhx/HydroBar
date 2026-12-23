//
//  DrinkPhraseParser.swift
//  HydroBarCore
//
//  « Un café de 25 cl ce matin » → une prise proposée, dans les 9 langues,
//  sans modèle. Une fausse saisie est plus grave qu'une saisie manquée : une
//  phrase n'est acceptée que comprise en entier. Rien n'est gardé.
//

import Foundation

struct DrinkPhraseParser {
    struct Proposal: Equatable {
        var ml: Double
        var drinkID: String
        var date: Date
        /// La quantité vient d'un contenant (« un verre »), pas d'un nombre avec unité.
        var isEstimated: Bool
    }

    enum Result: Equatable {
        case proposal(Proposal)
        /// Une saisie, mais il manque la quantité (« j'ai bu un thé » sans contenant connu).
        case missingAmount(drinkID: String, date: Date)
        case outOfRange
        case notAnIntake
    }

    /// Pourquoi une phrase n'est pas une saisie.
    enum Refusal: Error, Equatable {
        case question, negation, thirdPerson, future, otherDrink, severalDrinks, tooOld
        /// Un mot inconnu, des quantités qui se contredisent, une heure à venir…
        case unclear
    }

    let language: String
    /// Boissons perso non archivées.
    let customDrinks: [DrinkKind]
    let presets: [QuickPreset]
    let now: Date
    let calendar: Calendar
    let locale: Locale

    /// Au-delà, ce n'est plus une phrase de saisie (le champ s'arrête à 300).
    private static let maxLength = 300

    func parse(_ raw: String) -> Result {
        (try? understood(raw)) ?? .notAnIntake
    }

    /// La raison du refus dans la langue de l'app ; nil si la phrase est une saisie.
    func refusal(of raw: String) -> Refusal? {
        do {
            _ = try understood(raw)
            return nil
        } catch { return error as? Refusal ?? .unclear }
    }

    /// Dans la langue de l'app, puis en anglais. Chaque lecture exige de
    /// connaître tous les mots : elles ne se mélangent pas.
    private func understood(_ raw: String) throws -> Result {
        guard raw.count <= Self.maxLength else { throw Refusal.unclear }
        let base = AssistantText.baseLanguage(language)
        do {
            return try read(raw, DrinkLexicon.of(base))
        } catch {
            guard base != "en", let result = try? read(raw, DrinkLexicon.of("en")) else { throw error }
            return result
        }
    }

    private func read(_ raw: String, _ lexicon: DrinkLexicon) throws -> Result {
        if raw.contains(where: { "?？¿".contains($0) }) { throw Refusal.question }
        let items = DrinkPhraseItem.items(raw, lexicon: lexicon, customDrinks: customDrinks, locale: locale)
        let meaningful = try DrinkPhraseItem.meaningful(items, language: lexicon.language)
        var reading = DrinkPhraseReading(items: meaningful, lexicon: lexicon, isBritish: region == "GB", isAmerican: region == "US")
        try reading.scan()
        let date = try DrinkMoment(reading: reading, now: now, calendar: calendar).date()
        guard let drinkID = try reading.drinkID() else { throw Refusal.unclear }
        // Un médicament dans la phrase : la prise ne l'emporte que si la boisson est nommée.
        guard reading.namesDrink || HealthAlert.find(in: AssistantText(raw, language: language)) == nil else { throw Refusal.unclear }
        guard let amount = try reading.amount(of: drinkID, glassOfWater: glassOfWater) else {
            guard reading.isStatement else { throw Refusal.unclear }
            return .missingAmount(drinkID: drinkID, date: date)
        }
        // Mêmes bornes que la saisie manuelle.
        guard HydrationLimits.single.contains(amount.ml) else { return .outOfRange }
        return .proposal(Proposal(ml: amount.ml, drinkID: drinkID, date: date, isEstimated: amount.isEstimated))
    }

    private var region: String? { locale.region?.identifier }

    /// « Un verre d'eau » : la touche d'eau de 150 à 300 ml la plus proche de 250.
    private var glassOfWater: Double? {
        presets.filter { $0.isWater && (150...300).contains($0.ml) }.map(\.ml).min { abs($0 - 250) < abs($1 - 250) }
    }
}
