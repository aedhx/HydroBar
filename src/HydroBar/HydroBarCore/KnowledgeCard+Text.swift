//
//  KnowledgeCard+Text.swift
//  HydroBar
//
//  Les textes des fiches « Comprendre ». Une question courte, deux phrases au
//  plus, la limite de la preuve dite quand elle est faible. Aucune promesse
//  de santé, aucune maladie nommée, jamais « rattraper » (KnowledgeCardTests).
//

import Foundation

extension KnowledgeCard {
    /// Clés du catalogue : le texte anglais. Des chaînes simples plutôt que
    /// `String(localized:)`, pour que les tests relisent chaque langue depuis
    /// la fiche, et parce qu'un « 20% of » n'est pas un format.
    private struct Wording {
        let title: String
        let answer: String
    }

    var titleKey: String { Self.wordings[id]?.title ?? "" }
    var answerKey: String { Self.wordings[id]?.answer ?? "" }

    var title: String { Bundle.main.localizedString(forKey: titleKey, value: nil, table: nil) }

    /// Un nombre ne quitte pas son unité en fin de ligne (« 2 » puis « L »).
    var answer: String {
        Bundle.main.localizedString(forKey: answerKey, value: nil, table: nil)
            .replacingOccurrences(of: #"(?<=\d) (?=\S)"#, with: "\u{a0}", options: .regularExpression)
    }

    private static let wordings: [ID: Wording] = [
        .needs: Wording(
            title: "How much water a day?",
            answer: """
                European reference values, including the water in food: about 2 L a day for women and 2.5 L for men, in mild \
                weather with moderate activity. Drinks alone make up less than that, and needs vary from person to person.
                """),
        .pregnancy: Wording(
            title: "Pregnant or breastfeeding?",
            answer: """
                European reference values, including the water in food: about 2.3 L a day during pregnancy and 2.7 L while \
                breastfeeding. Your doctor or midwife can give you a figure that suits you better.
                """),
        .foodShare: Wording(
            title: "Does food count?",
            answer: """
                Yes: according to a US report, about 20% of the day's water comes from food and 80% from drinks. HydroBar only \
                counts what you log.
                """),
        .coffeeTea: Wording(
            title: "Do coffee and tea count?",
            answer: """
                Yes, they are part of the day's drinks. In a single trial of 72 men, coffee and tea led to no more urine than \
                water over 4 hours.
                """),
        .caffeineLimit: Wording(
            title: "How much caffeine a day?",
            answer: """
                For healthy adults, up to 400 mg spread over the day raises no safety concern, according to the European Food \
                Safety Authority. When pregnant or breastfeeding, the reference is at most 200 mg a day.
                """),
        .coffeeSleep: Wording(
            title: "Does late coffee affect sleep?",
            answer: """
                It can, in some adults, especially close to bedtime. An analysis of 24 studies puts the last coffee about 9 \
                hours before bed: an estimate, not a rule.
                """),
        .sugaryDrinks: Wording(
            title: "What about sugary drinks?",
            answer: """
                They bring water, but sugar too: the World Health Organization advises keeping added sugars and those in juice \
                under 10% of the day's energy. The British health service suggests at most one small glass of juice a day, 150 \
                ml.
                """),
        .alcohol: Wording(
            title: "Does alcohol hydrate?",
            answer: """
                Better not to count on it: alcohol can cause dehydration. In a single trial of older men, wine and spirits led \
                to more urine over 4 hours than drinks without alcohol.
                """),
        .milk: Wording(
            title: "Does milk hydrate?",
            answer: """
                Yes, and lower-fat milk counts among the day's drinks. In a single trial of 72 men, the body held on to milk \
                better than water over 2 hours.
                """),
        .sparkling: Wording(
            title: "Does sparkling water count?",
            answer: """
                Yes, like still water: in a single trial of 72 men, it led to no more urine over 4 hours. The French health \
                insurance advises choosing one that is low in sodium.
                """),
        .sport: Wording(
            title: "How much to drink during exercise?",
            answer: """
                It depends on you: sweating varies a lot from person to person. Weighing yourself before and after gives an \
                idea; the aim is to lose no more than 2% of your weight, and not to gain any.
                """),
        .heat: Wording(
            title: "Drink more when it's hot?",
            answer: """
                Yes, you may need more, especially if you sweat. A little at a time and often works better than a lot at once, \
                according to US advice for people who work in the heat.
                """),
        .tooMuch: Wording(
            title: "Can you drink too much?",
            answer: """
                Yes, though it is rare: the kidneys clear at most 0.7 to 1 L an hour, and drinking faster than that can be \
                dangerous. No daily maximum fits everyone.
                """),
        .noCatchUp: Wording(
            title: "What if I drank little today?",
            answer: """
                Simply return to your usual pace, without drinking a lot at once: the kidneys clear at most 0.7 to 1 L an \
                hour. Prefer small amounts, spread out; tomorrow is another day.
                """),
        .beforeBed: Wording(
            title: "Drinking before bed?",
            answer: """
                If you get up at night to pee, drink less in the evening, especially in the 2 hours before bed. Your total for \
                the day can stay the same.
                """),
        .thirst: Wording(
            title: "Is thirst enough?",
            answer: """
                For most healthy people, yes: day to day, it is a good guide. Drink more when it's hot or you exercise, and \
                make sure you drink enough as you age, because thirst can weaken.
                """),
        .urine: Wording(
            title: "What does urine colour tell you?",
            answer: """
                For most adults, clear pale yellow is a good everyday sign. This guide does not hold after 65, when a study \
                found it too inaccurate, and it is never a diagnosis.
                """),
        .weight: Wording(
            title: "Does drinking water help you lose weight?",
            answer: """
                No one can promise that. In a few trials, adults with excess weight who drank more water lost a little more; a \
                trial in teenagers found no effect.
                """),
        .skinDetox: Wording(
            title: "Skin, detox: what do we know?",
            answer: """
                We don't know whether drinking more really changes the skin: studies are few and weak. As for “detox” diets, \
                there is not enough evidence that they clear toxins.
                """),
        .headacheFocus: Wording(
            title: "Headaches and focus?",
            answer: """
                Lacking water can slightly reduce attention, but that does not prove that drinking more helps. For headaches, \
                2 small trials in people prone to them disagree: one noted better daily comfort, the other no clear effect.
                """),
        .habitTime: Wording(
            title: "How long does a habit take?",
            answer: """
                Often about 2 months, not 21 days, and sometimes much longer. It varies widely from person to person, from 4 \
                to 335 days, and studies are still few.
                """),
        .goalMethod: Wording(
            title: "Where does my goal come from?",
            answer: """
                You choose it; it starts at 2 L. During the first setup only, HydroBar can suggest one from your weight: 30 ml \
                per kilo, plus 500 ml if you chose “I exercise or it's hot”, rounded to 50 ml, as a starting point and not \
                medical advice.
                """),
        .drinkShare: Wording(
            title: "How is a drink counted?",
            answer: """
                Each drink counts for a share of its volume: water 100%, tea, milk and soup 90%, coffee and juice 80%, soda \
                60%. These are HydroBar's choices, not measurements; for your own drinks, you set the share.
                """),
    ]
}
