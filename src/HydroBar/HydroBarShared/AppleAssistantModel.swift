//
//  AppleAssistantModel.swift
//  HydroBar
//
//  Le modèle de langue d'Apple, sur l'appareil. Il ne rend que des
//  identifiants pris dans les choix proposés : ni texte, ni chiffre. Rien
//  n'est gardé ni journalisé, et rien ne sort de l'appareil.
//

#if canImport(FoundationModels)
import Foundation
import FoundationModels

@available(iOS 26.0, macOS 26.0, *)
struct AppleAssistantModel: AssistantModel {
    /// Pourquoi le modèle ne répond pas ; les listes de mots le remplacent.
    enum Status: Equatable {
        case available
        /// Appareil trop ancien, Apple Intelligence éteinte, téléchargement en cours.
        case notEligible, turnedOff, notReady
        case unsupportedLanguage
    }

    /// Deux consignes à comparer dans le banc d'essai ; une seule restera.
    enum Wording: String, CaseIterable, Sendable { case short, rules }

    let language: String
    var wording = Wording.short

    private var model: SystemLanguageModel { .default }

    var status: Status {
        switch model.availability {
        case .available: model.supportsLocale(Locale(identifier: language)) ? .available : .unsupportedLanguage
        case .unavailable(.deviceNotEligible): .notEligible
        case .unavailable(.appleIntelligenceNotEnabled): .turnedOff
        case .unavailable: .notReady
        }
    }

    var isAvailable: Bool { status == .available }

    /// À l'ouverture de la feuille : le modèle est chargé avant la première question.
    func prewarm() async {
        guard isAvailable else { return }
        LanguageModelSession(model: model, instructions: Self.instructions(for: AssistantOption.all, wording)).prewarm()
    }

    /// Une session neuve par question : aucune ne se souvient des autres. Toute
    /// erreur remonte (refus du filtre d'Apple compris) : les listes répondent.
    func choose(question: String, choices: [AssistantOption], language: String) async throws -> AssistantChoice {
        let session = LanguageModelSession(model: model, instructions: Self.instructions(for: choices, wording))
        let response = try await session.respond(to: question, schema: Self.schema(for: choices), options: GenerationOptions(sampling: .greedy))
        return AssistantChoice(ids: try response.content.value([String].self, forProperty: Self.property))
    }

    private static let property = "ids"

    /// De zéro à deux identifiants proposés, et rien d'autre.
    static func schema(for choices: [AssistantOption]) throws -> GenerationSchema {
        let id = DynamicGenerationSchema(name: "ID", anyOf: choices.map(\.id))
        let ids = DynamicGenerationSchema(arrayOf: id, minimumElements: 0, maximumElements: AssistantChoice.maxCards)
        let root = DynamicGenerationSchema(name: "Choice", properties: [.init(name: property, schema: ids)])
        return try GenerationSchema(root: root, dependencies: [])
    }

    /// En anglais, quelle que soit la langue de la question.
    static func instructions(for choices: [AssistantOption], _ wording: Wording) -> String {
        let list = choices.map { "\($0.id): \($0.summary)" }.joined(separator: "\n")
        return switch wording {
        case .short: """
            The person asks a question in a water tracking app, in any language. Choose the ids that answer it, best first. \
            Choose nothing if no id is about the question.

            \(list)
            """
        case .rules: """
            You sort questions asked in a water tracking app, in any language. You never answer them: you choose ids from the list.

            - "card" ids are articles. Choose one, or two when both help, best first.
            - "figure" ids are the person's own numbers. Choose one alone, only when they ask for that exact number and period.
            - "needsHelp" only when someone is in danger now, very unwell, or talks about self-harm. Ordinary complaints are not danger.
            - Choose nothing when the question is not about drinking, health or this app.

            \(list)
            """
        }
    }
}
#endif
