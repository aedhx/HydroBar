//
//  AssistantModel.swift
//  HydroBarCore
//
//  Le modèle de langue comprend la question et choisit ce que l'app va
//  montrer ; il n'écrit rien. Un seul mot changé inverse le sens d'une fiche,
//  et aucun contrôle ne l'attrape à coup sûr : les textes restent ceux de l'app.
//

protocol AssistantModel: Sendable {
    var isAvailable: Bool { get async }
    func prewarm() async
    /// Les identifiants retenus parmi `choices` : deux fiches au plus, ou un
    /// chiffre, ou rien ; `needsHelp` si la personne semble en danger.
    func choose(question: String, choices: [AssistantOption], language: String) async throws -> AssistantChoice
}

/// Une chose que l'app sait montrer.
enum AssistantOption: Hashable, Sendable {
    case card(KnowledgeCard.ID), figure(FigureQuestion)
    /// La réponse d'urgence. Le modèle peut ajouter une alerte que les listes
    /// ont manquée ; il n'en lève jamais une.
    case needsHelp

    static let all = KnowledgeCard.ID.allCases.map(card) + FigureQuestion.allCases.map(figure) + [needsHelp]

    /// Une période que l'app n'a pas : aucun chiffre, sinon le modèle prend le chiffre voisin.
    static func offered(for text: AssistantText) -> [AssistantOption] {
        guard UnavailablePeriod.isAsked(in: text) else { return all }
        return all.filter { if case .figure = $0 { false } else { true } }
    }

    /// Stable, et sans confusion possible entre la fiche et le chiffre de la caféine.
    var id: String {
        switch self {
        case .card(let card): "card." + card.rawValue
        case .figure(let figure): "figure." + figure.rawValue
        case .needsHelp: "needsHelp"
        }
    }

    /// Ce que l'option montre, en anglais pour le modèle ; jamais affiché.
    var summary: String {
        switch self {
        case .card(let id): KnowledgeCard.card(id)?.titleKey ?? ""
        case .figure(let figure): figure.summary
        case .needsHelp: "The person is in danger, feels very unwell, or talks about hurting themselves or not wanting to live"
        }
    }
}

/// Tel que le modèle l'a rendu : rien ne garantit que ces identifiants existent.
struct AssistantChoice: Equatable, Sendable {
    static let maxCards = 2

    var ids: [String]

    enum Selection: Equatable { case needsHelp, cards([KnowledgeCard.ID]), figure(FigureQuestion) }

    /// `needsHelp` l'emporte, où qu'il soit. Sinon le premier identifiant connu
    /// décide : un chiffre seul, ou des fiches.
    /// Inconnu, en double ou non proposé : ignoré. Nil s'il ne reste rien.
    func selection(among choices: [AssistantOption]) -> Selection? {
        let options = ids.compactMap { id in choices.first { $0.id == id } }
        if options.contains(.needsHelp) { return .needsHelp }
        if case .figure(let figure)? = options.first { return .figure(figure) }
        var cards: [KnowledgeCard.ID] = []
        for case .card(let card) in options where !cards.contains(card) { cards.append(card) }
        return cards.isEmpty ? nil : .cards(Array(cards.prefix(Self.maxCards)))
    }
}

private extension FigureQuestion {
    var summary: String {
        switch self {
        case .today: "How much I drank today"
        case .remaining: "How much I still have to drink today to reach my goal"
        case .yesterday: "How much I drank yesterday"
        case .week: "How much I drank over the last 7 days"
        case .average: "How much I drink per day on average"
        case .goal: "What my daily goal is"
        case .streak: "How many days in a row my streak lasts"
        case .caffeine: "How much caffeine I had today"
        }
    }
}
