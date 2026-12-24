//
//  AssistantPanelMacTests.swift
//  HydroBarTests
//
//  « Demander » dans le popover de 320 pt : ouvert ou replié, avec n'importe
//  quelle réponse, le popover garde la même taille.
//

#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct AssistantPanelMacTests {
    private static let width: CGFloat = 320 - 40

    private func size(_ view: some View, width: CGFloat = Self.width) -> CGSize {
        NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    private var answers: [AssistantAnswer] {
        [.emergency(.medical, number: "112"), .emergency(.distress, number: nil), .intake(drinkID: "coffee", ml: 250, date: Date(), isEstimated: true),
         .intake(drinkID: "tea", ml: nil, date: Date(), isEstimated: false), .readOnly, .sentence(AssistantAnswerText.neutral),
         .cards([.needs, .thirst, .tooMuch]), .topics]
    }

    private func today(_ asking: AssistantAsking, maxHeight: CGFloat = 2000) -> some View {
        MainContentView(manager: .shared, plates: .constant(PopoverPlateState()), asking: .constant(asking), maxHeight: maxHeight,
                        onEditCue: { _ in }, openStatistics: {})
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: 320)
    }

    @Test func thePopoverNeverGrows() {
        for maxHeight in [2000, 400] as [CGFloat] {
            let folded = size(today(AssistantAsking(), maxHeight: maxHeight), width: 320)
            #expect(folded.height > 200)
            var asking = AssistantAsking()
            asking.open()
            #expect(size(today(asking, maxHeight: maxHeight), width: 320) == folded)
            for (index, answer) in answers.enumerated() {
                asking.question = "question \(index)"
                asking.submit { _ in answer }
                #expect(size(today(asking, maxHeight: maxHeight), width: 320) == folded, "\(answer)")
            }
        }
    }

    @Test func everyAnswerKeepsTheWidth() {
        for answer in answers {
            let view = AssistantAnswerMac(manager: .shared, answer: answer, isTypingQuestion: false, onAdd: { _, _, _ in })
            #expect(size(view).width <= Self.width, "\(answer)")
        }
        for number in ["112", nil] {
            #expect(size(AssistantEmergencyMac(kind: .medical, number: number)).width <= Self.width)
            #expect(size(AssistantEmergencyMac(kind: .distress, number: number)).width <= Self.width)
            #expect(size(AssistantEmergencyLineMac(number: number)).width <= Self.width)
        }
    }

    /// Aucune adresse `tel:` sur le Mac : rien ne s'ouvre, le numéro se copie.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func nothingOpensThePhone() {
        let source = SourceCatalog.source("HydroBar/AssistantAnswerMac.swift") + SourceCatalog.source("HydroBar/AssistantPanelMac.swift")
        for word in ["phoneURL", "tel:", "openURL", "NSWorkspace.shared.open"] { #expect(!source.contains(word), "\(word)") }
    }
}
#endif
