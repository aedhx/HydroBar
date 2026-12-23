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
}
