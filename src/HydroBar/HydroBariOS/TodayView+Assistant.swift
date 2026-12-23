//
//  TodayView+Assistant.swift
//  HydroBariOS
//
//  « Demander » depuis Aujourd'hui : un bouton à côté de « Modifier
//  Aujourd'hui », au bas de la vitre. Pas dans l'en-tête : un troisième rond
//  y décentrerait le titre et pèserait sur l'écran Essentiel. Ici, il partage
//  une ligne qui existe déjà : ni l'anneau ni la série ne bougent.
//

import SwiftUI

extension TodayView {
    /// Côte à côte ; sur un petit écran, « Modifier » perd d'abord son icône ;
    /// aux grandes tailles, l'un sous l'autre.
    var bottomButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                askButton.fixedSize()
                editButton
            }
            HStack(spacing: 8) {
                askButton.fixedSize()
                editButton.labelStyle(.titleOnly)
            }
            VStack(spacing: 10) {
                askButton
                editButton
            }
        }
    }

    private var askButton: some View {
        Button { showsAssistant = true } label: {
            Label(AssistantAnswerText.title, systemImage: "text.bubble.fill")
                .modifier(PaneCapsule())
        }
        .buttonStyle(PressableStyle())
    }

    /// « Modifier Aujourd'hui ».
    private var editButton: some View {
        Button { setEditing(true) } label: {
            Label(String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode"),
                  systemImage: "slider.horizontal.3")
                .modifier(PaneCapsule())
        }
        .buttonStyle(PressableStyle())
    }
}

private struct PaneCapsule: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Capsule().fill(Brand.glassControl))
            .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
            .contentShape(Capsule())
    }
}

/// La feuille, et la prise qu'elle a ajoutée : « Annuler » se propose une fois
/// l'écran découvert, comme après une touche.
struct AssistantHost: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @Binding var isShown: Bool
    let onAdded: (IntakeEvent) -> Void
    @State private var added: IntakeEvent?

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isShown, onDismiss: offerUndo) {
            AssistantSheet(manager: manager) { added = $0 }
        }
    }

    private func offerUndo() {
        guard let event = added else { return }
        added = nil
        onAdded(event)
    }
}
