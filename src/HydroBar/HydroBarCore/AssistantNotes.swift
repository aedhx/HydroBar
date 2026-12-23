//
//  AssistantNotes.swift
//  HydroBarCore
//
//  Tout ce que le modèle de langue a le droit de savoir : quelques fiches.
//  Aucun chiffre de la personne : le code les donne lui-même
//  (FigureQuestion). Rien n'est affiché ni gardé.
//

struct AssistantNotes: Equatable, Sendable {
    let cards: [KnowledgeCard.ID]

    /// Les textes donnés au modèle, dans la langue de la personne.
    var text: String { cards.compactMap(KnowledgeCard.card).map { "\($0.title) \($0.answer)" }.joined(separator: "\n") }
}

extension KnowledgeCard {
    /// Le titre demande si l'alcool hydrate, si boire fait maigrir : la réponse ne le confirme pas.
    var isTitleUnconfirmed: Bool { [.alcohol, .weight, .skinDetox, .headacheFocus].contains(id) }
}
