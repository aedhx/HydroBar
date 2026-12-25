#if os(macOS)
import SwiftUI
@testable import HydroBar

/// Une page du popover seule, sur son fond : ce que `MainView` ne montre qu'après un clic.
struct PopoverPage<Content: View>: View {
    let content: Content
    init(_ content: Content) { self.content = content }

    var body: some View {
        content
            .padding(Theme.Spacing.inset)
            .modifier(PopoverCard())
            .frame(width: 320)
            .fixedSize(horizontal: false, vertical: true)
            .modifier(PopoverGround())
            .modifier(CardStyleRoot())
    }
}

/// L'anneau du clavier de la Feutrine sur chacun de ses fonds : hors écran, un bouton ne prend pas le clavier.
@MainActor func focusPage() -> AnyView? {
    AnyView(PopoverPage(VStack(spacing: 20) {
        Text(verbatim: "Sur la carte").overlay { FeltFocusOutline(radius: 5) }
        Button("Annuler") {}.popoverButton().overlay { FeltFocusOutline(radius: 7) }
        Button("Ajouter") {}.popoverButton(isMain: true).overlay { FeltFocusOutline(radius: 7) }
        Button("Boire 30 cl") {}.popoverButton().controlSize(.small).overlay { FeltFocusOutline(radius: 7) }
            .padding(14).frame(maxWidth: .infinity).modifier(PopoverPlate())
        Text(verbatim: "Sur le ciel").foregroundStyle(ThemedColor(.primary, \.ink)).overlay { FeltFocusOutline(radius: 5) }
            .padding(14).frame(maxWidth: .infinity).background { FeltCloth(\.sky) }
    }.frame(maxWidth: .infinity)))
}

/// La fiche sur la caféine, telle que sa bulle la montre.
@MainActor func caffeineBubble() -> AnyView? {
    KnowledgeCard.card(.caffeineLimit).map { AnyView(KnowledgeBubble(card: $0).fixedSize(horizontal: false, vertical: true).modifier(CardStyleRoot())) }
}

/// La recherche de « Comprendre », dans les couleurs des Réglages.
@MainActor func searchPage() -> some View {
    KnowledgeSearchCards(goalSuggestionsOff: false).padding(20).frame(width: 460).fixedSize(horizontal: false, vertical: true)
        .modifier(CardStyleRoot(forced: .glass))
}
#endif
