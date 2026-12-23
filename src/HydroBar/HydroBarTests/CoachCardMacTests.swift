//
//  CoachCardMacTests.swift
//  HydroBarTests
//
//  La plaque du coach dans le popover de 320 pt : dans les neuf langues,
//  elle garde sa largeur et reste basse, et sans conseil il n'y a rien. La
//  priorité des plaques est dans `PopoverPlateStateTests`.
//

#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct CoachCardMacTests {
    /// Le popover, moins ses deux marges de 20 pt.
    private static let width: CGFloat = 320 - 40

    private struct Words {
        let title: String, message: String, action: String
    }

    private func value(_ key: String, _ language: String) throws -> String {
        guard language != "en" else { return key }
        return try #require(SourceCatalog.value(SourceCatalog.strings(SourceCatalog.localizable), key: key, language: language))
    }

    /// Les quatre plaques, avec les plus longues valeurs qu'elles reçoivent.
    private func plates(_ language: String) throws -> [Words] {
        let locale = Locale(identifier: language)
        let drink = String(format: try value("Drink %@", language), "10.1 oz")
        let day = try #require((1...7).map { weekday -> String in
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return calendar.weekdaySymbols[weekday - 1]
        }.max { $0.count < $1.count })
        return [
            Words(title: try value("Time for a break", language),
                  message: String(format: try value("Your quiet stretch is %1$@ – %2$@. A glass now, and the evening will be easy.", language),
                                  CoachText.clock(14 * 60, locale: locale), CoachText.clock(17 * 60, locale: locale)),
                  action: drink),
            Words(title: try value("An early start", language),
                  message: String(format: try value("On %@s, you often drink less. Starting early helps.", language), day), action: drink),
            Words(title: try value("Coffee time", language),
                  message: try value("Fancy a coffee? Now is a good time: later, it can disturb your sleep.", language),
                  action: try value("Got it", language)),
            Words(title: try value("Make it a habit?", language),
                  message: try value("Tie this glass to a moment that comes back every day.", language),
                  action: try value("Choose a Moment", language)),
        ]
    }

    private func size(_ view: some View) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: Self.width, height: .greatestFiniteMagnitude))
    }

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["en"] + SourceCatalog.languages)
    func theCardFitsThePopover(language: String) throws {
        for words in try plates(language) {
            let card = CoachCardMac(symbol: "drop.fill", title: words.title, message: words.message, action: words.action,
                                    onAction: {}, onDismiss: {})
            let fitted = size(card)
            #expect(fitted.width <= Self.width, "\(words.title) [\(language)]")
            // Un titre, trois lignes au plus et le bouton.
            #expect(fitted.height <= 120, "\(words.title) [\(language)] : \(fitted.height)")
        }
    }

    /// Aucun vide dans le popover : l'emplacement ne compte pas dans la pile.
    @Test func withoutAdviceTheSlotIsNotThere() {
        let slot = PopoverPlateSlot(manager: .shared, plates: .constant(PopoverPlateState()), onEditCue: { _ in }).padding(.horizontal, 20)
        let with = size(VStack(spacing: 24) { Color.red.frame(height: 10); slot; Color.red.frame(height: 10) })
        #expect(with.height == 44)
    }
}
#endif
