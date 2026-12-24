//
//  KnowledgeSettingsCard.swift
//  HydroBar
//
//  « Comprendre » dans la page Hydratation des réglages (spec Coach et
//  assistant § A1) : les fiches de l'iPhone, repliées par défaut, et leur
//  recherche. La carte repliée oublie le texte cherché.
//

import SwiftUI

struct KnowledgeSettingsCard: View {
    let goalSuggestionsOff: Bool
    @State private var isExpanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var expansion: Binding<Bool> {
        $isExpanded.animation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion))
    }

    var body: some View {
        SettingsCard(footer: isExpanded ? Text(verbatim: KnowledgeCardText.disclaimer) : nil) {
            DisclosureGroup(isExpanded: expansion) {
                if isExpanded {
                    KnowledgeSearchCards(goalSuggestionsOff: goalSuggestionsOff)
                        .padding(.top, 8)
                        .padding(.leading, 4)
                }
            } label: {
                Text(verbatim: KnowledgeCardText.sectionTitle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { expansion.wrappedValue.toggle() }
            }
        }
    }
}

/// Le champ, puis les fiches.
struct KnowledgeSearchCards: View {
    let goalSuggestionsOff: Bool
    @State private var search: KnowledgeSearch

    init(goalSuggestionsOff: Bool) {
        self.goalSuggestionsOff = goalSuggestionsOff
        _search = State(initialValue: KnowledgeSearch(language: HydrationManager.textLanguage, goalSuggestionsOff: goalSuggestionsOff))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            field
            if let alert = search.alert {
                HealthAlertView(alert: alert)
                    .padding(.vertical, 4)
            } else if search.findsNothing {
                Text(verbatim: KnowledgeCardText.nothingFound)
                    .font(Theme.Font.callout)
                    .foregroundStyle(.secondary)
            }
            KnowledgeCardRows(cards: search.cards)
            if !search.isBlank {
                EmergencyLine().padding(.top, 4)
            }
        }
        .modifier(KnowledgeSearchTiming(search: $search))
        .onChange(of: goalSuggestionsOff) { search.goalSuggestionsOff = goalSuggestionsOff }
        // La fenêtre des réglages peut rester en mémoire une fois fermée.
        .onDisappear { search.text = "" }
    }

    private var field: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(text: $search.text) { Text(verbatim: KnowledgeCardText.searchPrompt) }
                .textFieldStyle(.plain)
                .accessibilityLabel(Text(verbatim: KnowledgeCardText.searchPrompt))
            if !search.text.isEmpty {
                Button { search.text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear", comment: "Good to Know: VoiceOver label of the button that empties the search field"))
            }
        }
        .font(Theme.Font.callout)
        .padding(.horizontal, 8)
        .frame(height: 26)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: Theme.Radius.control))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control).strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
    }
}
