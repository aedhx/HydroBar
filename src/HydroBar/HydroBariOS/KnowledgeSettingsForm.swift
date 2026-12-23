//
//  KnowledgeSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Comprendre (spec Coach et assistant § A1) : les fiches
//  sourcées, une ligne chacune, dépliées au toucher.
//

import SwiftUI

struct KnowledgeSettingsForm: View {
    var body: some View {
        Form {
            Section {
                KnowledgeCardRows()
            } footer: {
                Text(verbatim: KnowledgeCardText.disclaimer)
            }
        }
        .navigationTitle(Text(verbatim: KnowledgeCardText.sectionTitle))
    }
}

#Preview {
    NavigationStack { KnowledgeSettingsForm() }
}
