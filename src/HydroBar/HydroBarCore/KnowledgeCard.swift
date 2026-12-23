//
//  KnowledgeCard.swift
//  HydroBar
//
//  Les fiches « Comprendre » (spec Coach et assistant § A1) : une question,
//  une réponse courte, sa source. Chaque affirmation a été relue sur la page
//  citée (docs/research/2026-12-22-vision-360/fiches-sources.md) : ne pas
//  changer un texte sans relire sa source. Les textes sont dans
//  KnowledgeCard+Text.swift. Pur.
//

import Foundation

struct KnowledgeCard: Identifiable, Equatable {
    /// Dans l'ordre d'affichage.
    enum ID: String, CaseIterable { // swiftlint:disable:this type_name
        case needs, pregnancy, foodShare, coffeeTea, caffeineLimit, coffeeSleep, sugaryDrinks, alcohol, milk
        case sparkling, sport, heat, tooMuch, noCatchUp, beforeBed, thirst, urine, weight, skinDetox
        case headacheFocus, habitTime, goalMethod, drinkShare
    }

    struct Source: Equatable {
        /// L'organisme ou la revue, tel quel dans toutes les langues.
        let organisation: String
        /// Publication, ou dernière relecture annoncée par la page.
        let year: Int?
        let url: URL

        fileprivate init(_ organisation: String, _ year: Int?, _ address: StaticString) {
            self.organisation = organisation
            self.year = year
            url = URL(string: "\(address)")!
        }
    }

    let id: ID
    /// Vide pour `goalMethod` et `drinkShare` : la source est l'app elle-même.
    let sources: [Source]

    static let all: [KnowledgeCard] = ID.allCases.map { KnowledgeCard(id: $0, sources: sources[$0] ?? []) }

    static func card(_ id: ID) -> KnowledgeCard? {
        all.first { $0.id == id }
    }

    /// Les fiches à montrer. Propositions d'objectif coupées (avis médical, ou
    /// un autre appareil) : pas de fiche sur leur calcul.
    static func visible(goalSuggestionsOff: Bool) -> [KnowledgeCard] {
        goalSuggestionsOff ? all.filter { $0.id != .goalMethod } : all
    }

    private static let sources: [ID: [Source]] = [
        .needs: [.efsaWater],
        .pregnancy: [.efsaWater],
        .foodShare: [.nationalAcademies],
        .coffeeTea: [.nhsDrinks, .hydrationIndex],
        .caffeineLimit: [.efsaCaffeine],
        .coffeeSleep: [.efsaCaffeine, .caffeineAndSleep],
        .sugaryDrinks: [.whoSugars, .nhsDrinks],
        .alcohol: [.nioshHeat, .alcoholTrial],
        .milk: [.nhsDrinks, .hydrationIndex],
        .sparkling: [.hydrationIndex, .ameliWater],
        .sport: [.sportsMedicine, .overhydration],
        .heat: [.nhsDrinks, .nioshHeat],
        .tooMuch: [.efsaWater, .nioshHeat],
        .noCatchUp: [.efsaWater, .nioshHeat],
        .beforeBed: [.urologyPatients, .guysAndStThomas],
        .thirst: [.nationalAcademies, .medlinePlus],
        .urine: [.nhsDrinks, .urineInOlderPeople],
        .weight: [.waterTrials],
        .skinDetox: [.hydrationReview],
        .headacheFocus: [.dehydrationAndCognition, .waterTrials],
        .habitTime: [.habitReview],
    ]
}

// MARK: - Sources

private extension KnowledgeCard.Source {
    static let efsaWater = Self("EFSA", 2017,
                                "https://www.efsa.europa.eu/sites/default/files/2017_09_DRVs_summary_report.pdf")
    static let efsaCaffeine = Self("EFSA", 2015,
                                   "https://www.efsa.europa.eu/sites/default/files/corporate_publications/files/efsaexplainscaffeine150527.pdf")
    static let nationalAcademies = Self("National Academies", 2004,
                                        "https://www.nationalacademies.org/news/report-sets-dietary-intake-levels-for-water-salt-and-potassium-to-maintain-health-and-reduce-chronic-disease-risk")
    static let nhsDrinks = Self("NHS", 2023,
                                "https://www.nhs.uk/live-well/eat-well/food-guidelines-and-food-labels/water-drinks-nutrition/")
    static let guysAndStThomas = Self("NHS, Guy's and St Thomas'", 2024,
                                      "https://www.guysandstthomas.nhs.uk/health-information/nocturia-getting-night-pee")
    static let whoSugars = Self("WHO", 2023,
                                "https://www.who.int/tools/elena/interventions/free-sugars-adults-ncds")
    static let nioshHeat = Self("CDC, NIOSH", 2017, "https://stacks.cdc.gov/view/cdc/45851")
    static let ameliWater = Self("Assurance maladie", 2026,
                                 "https://www.ameli.fr/assure/sante/themes/alimentation/alimentation-adulte/alimentation-adulte-types-aliments/eau")
    static let medlinePlus = Self("MedlinePlus", 2023, "https://medlineplus.gov/dehydration.html")
    static let urologyPatients = Self("European Association of Urology", 2026,
                                      "https://patients.uroweb.org/condition/nocturia/treatment-options-nocturia/self-management-of-nocturia-symptoms")
    static let sportsMedicine = Self("American College of Sports Medicine", 2007, "https://pubmed.ncbi.nlm.nih.gov/17277604/")
    static let hydrationIndex = Self("American Journal of Clinical Nutrition", 2016, "https://pubmed.ncbi.nlm.nih.gov/26702122/")
    static let urineInOlderPeople = Self("American Journal of Clinical Nutrition", 2016, "https://pubmed.ncbi.nlm.nih.gov/27225436/")
    static let caffeineAndSleep = Self("Sleep Medicine Reviews", 2023, "https://pubmed.ncbi.nlm.nih.gov/36870101/")
    static let alcoholTrial = Self("Nutrients", 2017, "https://pubmed.ncbi.nlm.nih.gov/28657601/")
    static let hydrationReview = Self("Nutrients", 2019, "https://pmc.ncbi.nlm.nih.gov/articles/PMC6356561/")
    static let waterTrials = Self("JAMA Network Open", 2024, "https://pmc.ncbi.nlm.nih.gov/articles/PMC11589796/")
    static let overhydration = Self("Journal of Clinical Medicine", 2014, "https://pmc.ncbi.nlm.nih.gov/articles/PMC4470181/")
    static let dehydrationAndCognition = Self("Medicine & Science in Sports & Exercise", 2018, "https://pubmed.ncbi.nlm.nih.gov/29933347/")
    static let habitReview = Self("Healthcare", 2024, "https://pmc.ncbi.nlm.nih.gov/articles/PMC11641623/")
}
