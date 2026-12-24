//
//  KnowledgeSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Comprendre (spec Coach et assistant § A1) : les fiches
//  sourcées, une ligne chacune, dépliées au toucher.
//

import SwiftUI

struct KnowledgeSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var showsAssistant = AssistantDebug.opensFromKnowledge
    /// La prise ajoutée d'ici : la plaque « Annuler » d'Aujourd'hui est derrière les réglages.
    @State private var added: IntakeEvent?

    var body: some View {
        Form {
            Section {
                askButton
                if let added { addedRow(added) }
            }
            Section {
                KnowledgeCardRows(goalSuggestionsOff: manager.goalSuggestionsAreOff)
            } footer: {
                Text(verbatim: KnowledgeCardText.disclaimer)
            }
        }
        .navigationTitle(Text(verbatim: KnowledgeCardText.sectionTitle))
        .sheet(isPresented: $showsAssistant) {
            // Le reste des Réglages est en Verre ; « Demander » suit le thème.
            AssistantSheet(manager: manager) { added = $0 }.modifier(CardStyleRoot())
        }
    }

    private var askButton: some View {
        Button {
            added = nil
            showsAssistant = true
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: AssistantAnswerText.title).foregroundStyle(Color.primary)
                    Text(verbatim: AssistantAnswerText.placeholder)
                        .font(.footnote)
                        // `.secondary` seul serait la teinte du bouton, assombrie.
                        .foregroundStyle(Color.secondary)
                }
            } icon: {
                Image(systemName: "text.bubble.fill")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
    }

    private func addedRow(_ event: IntakeEvent) -> some View {
        HStack {
            Text(verbatim: AssistantAnswerText.added(manager.datedAddedText(for: event)))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Undo", comment: "Undo menu item")) {
                manager.removeEvent(id: event.id)
                added = nil
            }
            .buttonStyle(.borderless)
        }
    }
}

#Preview {
    NavigationStack { KnowledgeSettingsForm(manager: .shared) }
}
