//
//  KnowledgeSettingsCard.swift
//  HydroBar
//
//  « Comprendre » dans la page Hydratation des réglages (spec Coach et
//  assistant § A1) : les fiches de l'iPhone, repliées par défaut.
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
                VStack(alignment: .leading, spacing: 8) {
                    askButton
                    KnowledgeCardRows(goalSuggestionsOff: goalSuggestionsOff)
                }
                .padding(.top, 8)
                .padding(.leading, 4)
            } label: {
                Text(verbatim: KnowledgeCardText.sectionTitle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { expansion.wrappedValue.toggle() }
            }
        }
    }
    /// Le champ s'ouvre dans le popover de la barre des menus, jamais dans une fenêtre.
    private var askButton: some View {
        Button {
            AppNavigation.shared.isAskRequested = true
            DeepLinkRouter.shared.presenter?.presentPopover(showing: .main)
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: AssistantAnswerText.title).fontWeight(.medium)
                    Text(verbatim: AssistantAnswerText.placeholder)
                        .font(Theme.Font.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "text.bubble.fill").foregroundStyle(Theme.water)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
