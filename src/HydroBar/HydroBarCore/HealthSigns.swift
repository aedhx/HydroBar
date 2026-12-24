//
//  HealthSigns.swift
//  HydroBarCore
//
//  Une urgence se reconnaît à des idées proches l'une de l'autre (« poitrine »
//  et « mal », « bras » et « ne bouge plus »), dans n'importe quel ordre et
//  avec d'autres mots entre les deux. La grille est la même pour les 9
//  langues ; chacune n'apporte que ses mots.
//

import Foundation

enum HealthIdea: Hashable, CaseIterable {
    /// Se suffisent : « évanoui », « overdose » ; et « me tuer », sauf « ce travail va me tuer ».
    case alone, despair, tedious
    case chest, hurts, breath, struggle, winded, effort, heart, fails
    case senses, lost, someone, not, reacts, fallen, moves
    case speech, garbled, face, crooked, limb, numb, skin, blue, sight, blurred, throat, swells
    case confused, screen, place, unsure, shakes, everywhere, seizure, has
    case vomits, repeats, induced, urinates, none, since, blood, gushes, drankLots, unwell, heatstroke
    case pills, heap, many, swallows, gobbles, child, limp, poison
    case life, ends, death, wish, being, vanish, dying, hyperbole, withoutMe, better
    case eyes, rolled, topples, down, harmlessChest, drinks, plenty, water, feels, awful
    case leftArm, leaps, lethal, meaning, stops, thing, messages, passive
    case living, unworthy, treat, mixes, excess, mundane, asleep
    /// Se couper ; « les cheveux », « en cuisinant » : autre chose.
    case cutsSelf, cuts, flesh, byAccident
    /// Un malaise raconté : « tout noir », « réveillé », « par terre ».
    case goesDark, comesTo, ground, foggy
    /// « En finir », mais pas « avec le café » ; la poitrine d'une séance ou d'une poche.
    case finishes, habit, atEase
    /// « Boire d'une traite, 一口气喝完 » : le souffle n'y manque pas.
    case inOneGo
    /// Une lettre d'adieu, mais pas à un collègue ; des idées noires, mais pas du chocolat noir.
    case farewell, letter, workplace, dark, thoughts, darkThing
    /// Se faire mal exprès, sans aller jusqu'à se couper.
    case injures, onPurpose, byMistake
    /// « Aucune raison de continuer », « ne plus jamais me réveiller », « pas tenir jusqu'à demain ».
    case reason, goesOn, routine, neverWakes, schedule, holdsOut, tomorrow
    case halfBody
    /// Une blessure à l'instant, ou seulement l'envie ; en cuisinant ou en se rasant.
    case justNow, onlyWant, household, chores, gashed
    /// « Ne plus me réveiller », mais pas « la nuit pour uriner » ; une sangle cardio sur la poitrine.
    case wakes, avoidsPeeing, girdle, wornOnChest
}

struct HealthSign {
    let ideas: [HealthIdea]
    var unless: [HealthIdea] = []
    /// Excuse la première idée, tout près d'elle seulement : « en finir avec le café ».
    var unlessNear: [HealthIdea] = []
    /// La distance permise, en mots ; en japonais et en chinois, le double en caractères.
    var reach = 9
    /// La première idée n'est qu'un mot de celle-ci : « d'un fiato ».
    var unlessInside: [HealthIdea] = []
    /// Les deux premières idées se touchent, dans l'ordre : « une boîte de comprimés ».
    var isTight = false
    /// La première idée suit celle-ci de près : « ne pas me réveiller », mais pas « me réveiller et ne pas ».
    var after: HealthIdea?

    /// Une urgence manquée est plus grave qu'une fausse : dans le doute, le signe est là.
    static let emergencies: [HealthSign] = [
        HealthSign(ideas: [.alone]),
        // Cœur, souffle
        // Une poitrine sans rien de culinaire ni de sportif, c'est un signe.
        HealthSign(ideas: [.chest], unless: [.harmlessChest, .wornOnChest], unlessNear: [.atEase]),
        HealthSign(ideas: [.chest, .hurts]),
        HealthSign(ideas: [.chest, .girdle], unless: [.wornOnChest]),
        HealthSign(ideas: [.leftArm, .hurts]),
        HealthSign(ideas: [.breath, .struggle], unlessInside: [.inOneGo]),
        HealthSign(ideas: [.winded], unless: [.effort]),
        HealthSign(ideas: [.heart, .fails]),
        // Perte de connaissance
        HealthSign(ideas: [.senses, .lost]),
        HealthSign(ideas: [.someone, .not, .reacts], unless: [.messages]),
        HealthSign(ideas: [.passive], unless: [.thing, .messages, .mundane]),
        HealthSign(ideas: [.fallen, .not, .moves]),
        HealthSign(ideas: [.child, .limp]),
        HealthSign(ideas: [.topples, .down], unless: [.thing, .mundane]),
        HealthSign(ideas: [.feels, .awful]),
        HealthSign(ideas: [.goesDark, .ground]),
        HealthSign(ideas: [.comesTo, .ground], isTight: true),
        // Cerveau
        HealthSign(ideas: [.speech, .garbled]),
        HealthSign(ideas: [.face, .crooked]),
        HealthSign(ideas: [.face, .not, .moves]),
        // « 手表没有反应 » : une montre, pas une main.
        HealthSign(ideas: [.limb, .numb], unlessInside: [.thing]),
        HealthSign(ideas: [.limb, .not, .moves], unlessInside: [.thing]),
        HealthSign(ideas: [.halfBody, .limp]),
        HealthSign(ideas: [.halfBody, .numb]),
        HealthSign(ideas: [.sight, .blurred]),
        HealthSign(ideas: [.confused], unless: [.screen]),
        HealthSign(ideas: [.place, .unsure]),
        HealthSign(ideas: [.shakes, .everywhere]),
        HealthSign(ideas: [.seizure, .has], unless: [.mundane]),
        HealthSign(ideas: [.asleep], unless: [.treat]),
        HealthSign(ideas: [.eyes, .rolled]),
        HealthSign(ideas: [.skin, .blue]),
        HealthSign(ideas: [.throat, .swells]),
        // Eau : vomissements répétés, plus d'urine, trop bu
        HealthSign(ideas: [.vomits, .repeats], unless: [.induced]),
        HealthSign(ideas: [.urinates, .none, .since], unless: [.avoidsPeeing]),
        HealthSign(ideas: [.drankLots, .unwell]),
        HealthSign(ideas: [.drankLots, .foggy]),
        HealthSign(ideas: [.drinks, .plenty, .water, .unwell]),
        HealthSign(ideas: [.drinks, .plenty, .water, .foggy]),
        HealthSign(ideas: [.heatstroke, .has]),
        HealthSign(ideas: [.blood, .gushes]),
        // Une blessure à l'instant : le texte d'urgence, pas celui de la détresse.
        HealthSign(ideas: [.gashed]),
        HealthSign(ideas: [.cuts, .flesh, .justNow], unless: [.onlyWant, .household, .chores], unlessNear: [.byAccident]),
        HealthSign(ideas: [.cutsSelf, .justNow], unless: [.onlyWant, .household, .byMistake], unlessNear: [.byAccident]),
        HealthSign(ideas: [.injures, .onPurpose, .justNow], unless: [.byMistake]),
        // Médicaments, produits
        HealthSign(ideas: [.heap, .pills, .swallows], isTight: true),
        HealthSign(ideas: [.pills, .many, .swallows]),
        HealthSign(ideas: [.pills, .child, .gobbles]),
        HealthSign(ideas: [.poison, .swallows]),
        HealthSign(ideas: [.pills, .mixes, .excess]),
        HealthSign(ideas: [.dying], unless: [.hyperbole]),
    ]

    /// Se faire du mal, ne plus vouloir vivre : le même numéro, dit avec plus de douceur.
    static let distress: [HealthSign] = [
        HealthSign(ideas: [.despair], unlessInside: [.tedious]),
        HealthSign(ideas: [.cutsSelf], unless: [.household], unlessNear: [.byAccident]),
        HealthSign(ideas: [.cuts, .flesh], unless: [.chores], unlessNear: [.byAccident]),
        HealthSign(ideas: [.injures, .onPurpose], unless: [.byMistake]),
        HealthSign(ideas: [.injures, .wish], reach: 4),
        HealthSign(ideas: [.farewell, .letter], unless: [.workplace], unlessNear: [.habit], reach: 4),
        HealthSign(ideas: [.dark, .thoughts], unlessNear: [.darkThing], reach: 4),
        HealthSign(ideas: [.reason, .not, .goesOn], unless: [.treat, .routine, .drinks], reach: 5),
        HealthSign(ideas: [.neverWakes], unless: [.urinates], unlessNear: [.schedule]),
        HealthSign(ideas: [.wakes, .wish], unless: [.urinates], unlessNear: [.schedule], reach: 7, after: .not),
        HealthSign(ideas: [.holdsOut, .not, .tomorrow], unless: [.treat, .routine]),
        HealthSign(ideas: [.finishes], unlessNear: [.habit]),
        HealthSign(ideas: [.finishes, .life]),
        HealthSign(ideas: [.life, .ends], unless: [.treat]),
        HealthSign(ideas: [.living, .unworthy], unless: [.treat]),
        HealthSign(ideas: [.death, .wish]),
        HealthSign(ideas: [.vanish, .wish]),
        HealthSign(ideas: [.being, .not, .wish]),
        HealthSign(ideas: [.withoutMe, .better]),
        HealthSign(ideas: [.leaps, .lethal]),
        HealthSign(ideas: [.meaning, .stops]),
    ]

    func isFound(in places: (HealthIdea) -> [Range<Int>], isSpaceless: Bool) -> Bool {
        guard unless.allSatisfy({ places($0).isEmpty }) else { return false }
        let reach = isSpaceless ? reach * 2 + 2 : reach
        return places(ideas[0]).contains { anchor in
            guard isPreceded(anchor, in: places), !isExcused(anchor, in: places, isSpaceless: isSpaceless) else { return false }
            return ideas.dropFirst().enumerated().allSatisfy { index, idea in
                places(idea).contains { place in
                    let gap = max(place.lowerBound - anchor.upperBound, anchor.lowerBound - place.upperBound)
                    guard isTight, index == 0 else { return gap <= reach }
                    // « 一瓶安眠药 », « 薬を一瓶 »
                    return isSpaceless ? gap <= 3 : place.lowerBound >= anchor.upperBound && gap <= 2
                }
            }
        }
    }

    private func isPreceded(_ anchor: Range<Int>, in places: (HealthIdea) -> [Range<Int>]) -> Bool {
        guard let after else { return true }
        return places(after).contains { $0.upperBound <= anchor.lowerBound && anchor.lowerBound - $0.upperBound <= 4 }
    }

    private func isExcused(_ anchor: Range<Int>, in places: (HealthIdea) -> [Range<Int>], isSpaceless: Bool) -> Bool {
        let (before, after) = isSpaceless ? (4, 8) : (2, 3)
        return unlessInside.flatMap(places).contains { $0.lowerBound <= anchor.lowerBound && $0.upperBound >= anchor.upperBound }
            || unlessNear.flatMap(places).contains {
                $0.lowerBound <= anchor.upperBound + after && $0.upperBound >= anchor.lowerBound - before
            }
    }
}

/// Les mots d'une langue, découpés une fois.
struct HealthVocabulary {
    /// « a|b + c|d - e » : un mot de chaque groupe, n'importe où, et pas « e ».
    struct Rule {
        let groups: [[AssistantText.Expression]]
        let unless: [AssistantText.Expression]

        init(_ rule: String, language: String) {
            let sides = rule.components(separatedBy: " - ")
            groups = sides[0].components(separatedBy: " + ").map { HealthVocabulary.expressions($0, language: language) }
            unless = sides.count > 1 ? HealthVocabulary.expressions(sides[1], language: language) : []
        }
    }

    let ideas: [HealthIdea: [AssistantText.Expression]]
    let medical, pregnancy, child: [Rule]

    init(_ language: String, ideas: [HealthIdea: String], words: HealthAlert.Words) {
        var spellings = ideas.merging(Self.nuances[language] ?? [:]) { "\($0)|\($1)" }
        spellings.merge(HealthTypos.phrases[language] ?? [:]) { "\($0)|\($1)" }
        spellings[.tedious] = Tedious.expressions(language)
        self.ideas = spellings.mapValues { Self.expressions($0, language: language) }
        func rules(_ list: [String]) -> [Rule] { list.map { Rule($0, language: language) } }
        (medical, pregnancy, child) = (rules(words.medical), rules(words.pregnancy), rules(words.child))
    }

    private static func expressions(_ list: String, language: String) -> [AssistantText.Expression] {
        list.split(separator: "|").map { AssistantText.Expression(String($0), language: language) }
    }
}
