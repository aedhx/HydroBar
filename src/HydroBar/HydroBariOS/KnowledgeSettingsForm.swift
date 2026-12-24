//
//  KnowledgeSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Comprendre (spec Coach et assistant § A1) : les fiches
//  sourcées, une ligne chacune, dépliées au toucher, et leur recherche. Le
//  texte cherché ne vit que dans cette page.
//

import SwiftUI

struct KnowledgeSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var search = KnowledgeSearch(language: HydrationManager.textLanguage)
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Form {
            if let alert = search.alert {
                Section { HealthAlertView(alert: alert) }
            }
            Section {
                KnowledgeCardRows(cards: search.cards(goalSuggestionsOff: manager.goalSuggestionsAreOff))
            } header: {
                // Sous une alerte, l'absence de fiche n'apprend rien.
                if search.findsNothing, search.alert == nil {
                    Text(verbatim: KnowledgeCardText.nothingFound).textCase(nil)
                }
            } footer: {
                Text(verbatim: KnowledgeCardText.disclaimer)
            }
        }
        .modifier(PrivacyMask(isPrivate: !search.isBlank))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !search.isBlank { EmergencyLine() }
        }
        .searchable(text: shownText, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(verbatim: KnowledgeCardText.searchPrompt))
        .modifier(KnowledgeSearchTiming(search: $search))
        .navigationTitle(Text(verbatim: KnowledgeCardText.sectionTitle))
    }

    /// Le champ du système n'est pas dans la page : `PrivacyMask` ne le couvre
    /// pas. Il se vide à l'écran dès que l'app n'est plus au premier plan, et
    /// retrouve son texte au retour.
    private var shownText: Binding<String> {
        let isShown = scenePhase == .active
        return Binding(get: { isShown ? search.text : "" }, set: { if isShown { search.text = $0 } })
    }
}

#Preview {
    NavigationStack { KnowledgeSettingsForm(manager: .shared) }
}
