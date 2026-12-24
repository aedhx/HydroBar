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
    @State private var search: KnowledgeSearch
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let alertRow = "alert"

    init(manager: HydrationManager) {
        self.manager = manager
        _search = State(initialValue: KnowledgeSearch(language: HydrationManager.textLanguage, goalSuggestionsOff: manager.goalSuggestionsAreOff))
    }

    var body: some View {
        // Liste descendue, l'alerte s'ajoute en haut, hors de l'écran : la page y remonte.
        ScrollViewReader { page in
            form.onChange(of: search.alertedAt) {
                guard search.alert != nil else { return }
                Task {
                    // La ligne doit d'abord exister.
                    try? await Task.sleep(for: .milliseconds(50))
                    withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { page.scrollTo(Self.alertRow, anchor: .top) }
                }
            }
        }
    }

    private var form: some View {
        SettingsForm {
            if let alert = search.alert {
                Section { HealthAlertView(alert: alert).id(Self.alertRow) }
            }
            Section {
                KnowledgeCardRows(cards: search.cards)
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
        .onChange(of: manager.goalSuggestionsAreOff) { search.goalSuggestionsOff = manager.goalSuggestionsAreOff }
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
