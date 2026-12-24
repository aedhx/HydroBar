//
//  KnowledgeSearchView.swift
//  HydroBar
//
//  Ce que la recherche de « Comprendre » partage entre l'iPhone et le Mac : le
//  rythme de la frappe, et ce que VoiceOver en dit.
//

import SwiftUI

/// L'alerte et « Aucune fiche » attendent une pause : rien ne clignote pendant la frappe.
struct KnowledgeSearchTiming: ViewModifier {
    @Binding var search: KnowledgeSearch

    func body(content: Content) -> some View {
        content
            .task(id: search.text) {
                guard !search.isBlank, await Self.pause(KnowledgeSearch.settleDelay) else { return }
                let wasEmpty = search.findsNothing
                if search.settle(), let alert = search.alert {
                    SpokenAlert.post(HealthAlertText.announcement(alert, number: HealthAlertText.number))
                } else if search.findsNothing, !wasEmpty, search.alert == nil {
                    SpokenAlert.post(KnowledgeCardText.nothingFound)
                }
                guard await Self.pause(KnowledgeSearch.releaseDelay) else { return }
                search.release()
            }
            .task {
                let language = search.language
                await Task.detached(priority: .userInitiated) { KnowledgeSearch.prepare(language: language) }.value
                #if DEBUG
                // Debug `-HBSearch <texte>` (captures) : le texte arrive seul dans le champ.
                if let text = UserDefaults.standard.string(forKey: "HBSearch") { search.text = text }
                #endif
            }
    }

    /// - Returns: faux si la frappe a repris.
    private static func pause(_ delay: Duration) async -> Bool {
        do { try await Task.sleep(for: delay) } catch { return false }
        return true
    }
}

enum SpokenAlert {
    /// VoiceOver le dit aussitôt, même pendant la frappe.
    static func post(_ text: String) {
        var text = AttributedString(text)
        text.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(text).post()
    }
}
