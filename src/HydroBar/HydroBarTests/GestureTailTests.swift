//
//  GestureTailTests.swift
//  HydroBarTests
//
//  Le geste qui ajoute depuis « Demander » ne déclenche rien de ce que le
//  panneau couvrait. Et ⌘Z pendant la frappe reste dans le champ.
//

#if os(macOS)
import AppKit
import Testing
@testable import HydroBar

@Suite struct GestureTailTests {
    private let start = Date(timeIntervalSince1970: 1_798_043_400)
    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    /// Rejoue `inputs` et rend ce qui est retenu.
    private func swallowed(isReturn: Bool = false, _ inputs: [(TimeInterval, GestureTail.Input)]) -> [Bool] {
        var tail = GestureTail(isReturn: isReturn, at: start, interval: 0.5)
        return inputs.map { tail.swallows($1, at: at($0)) }
    }

    @Test func theSecondClickGoesNowhere() {
        // À côté ou un peu décalé, macOS peut compter un premier clic : la durée le retient.
        #expect(swallowed([(0.2, .mouseDown(rank: 2)), (0.3, .mouseUp)]) == [true, true])
        #expect(swallowed([(0.4, .mouseDown(rank: 1)), (0.45, .mouseUp)]) == [true, true])
    }

    @Test func aThirdClickBelongsToTheSameGesture() {
        #expect(swallowed([(0.4, .mouseDown(rank: 2)), (0.45, .mouseUp), (0.9, .mouseDown(rank: 3)), (0.95, .mouseUp)]).allSatisfy { $0 })
    }

    /// Le second clic gardé enfoncé, sur « Maintenir pour ajouter » : rien avant de le relâcher.
    @Test func aHeldSecondClickGoesNowhere() {
        var tail = GestureTail(isReturn: false, at: start, interval: 0.5)
        let down = tail.swallows(.mouseDown(rank: 2), at: at(0.2))
        #expect(down && !tail.isOver(at: at(5)))
        let up = tail.swallows(.mouseUp, at: at(5))
        #expect(up && !tail.isOver(at: at(5.4)) && tail.isOver(at: at(5.5)))
    }

    @Test func aLaterClickWorks() {
        #expect(swallowed([(0.6, .mouseDown(rank: 1)), (0.7, .mouseUp)]) == [false, false])
    }

    @Test func aHeldReturnGoesNowhereUntilReleased() {
        var tail = GestureTail(isReturn: true, at: start, interval: 0.5)
        for second in [0.3, 0.6, 2, 9] {
            let isSwallowed = tail.swallows(.returnDown(isRepeat: true), at: at(second))
            #expect(isSwallowed && !tail.isOver(at: at(second)))
        }
        let up = tail.swallows(.returnUp, at: at(10)), again = tail.swallows(.returnDown(isRepeat: false), at: at(10.3))
        #expect(up && again)
        let released = tail.swallows(.returnUp, at: at(10.4)), later = tail.swallows(.returnDown(isRepeat: false), at: at(11))
        #expect(released && !later)
    }

    /// Une touche relâchée ailleurs ne bloque ni la souris, ni la prochaine frappe.
    @Test func aMissedReleaseBlocksNothing() {
        #expect(swallowed(isReturn: true, [(3, .mouseDown(rank: 1)), (3.1, .mouseUp), (4, .returnDown(isRepeat: false))]) == [false, false, false])
    }
}

@Suite @MainActor struct TextUndoTests {
    @Test func whileTypingUndoBelongsToTheText() {
        let text = NSTextView()
        text.allowsUndo = true
        #expect(AppDelegate.editedText(in: text) === text)
        text.isEditable = false
        #expect(AppDelegate.editedText(in: text) == nil)
        #expect(AppDelegate.editedText(in: NSView()) == nil)
        #expect(AppDelegate.editedText(in: nil) == nil)
    }

    /// « Demander » ouvert, le foyer sur la date ou nulle part : ⌘Z ne retire rien
    /// derrière le panneau. Le texte garde le sien ; fermé, la boisson revient à ⌘Z.
    @Test func neverRemovesADrinkBehindAsking() {
        let text = NSTextView(), date = NSDatePicker()
        #expect(AppDelegate.editUndo(for: date, isAsking: true) == .nothing)
        #expect(AppDelegate.editUndo(for: nil, isAsking: true) == .nothing)
        #expect(AppDelegate.editUndo(for: text, isAsking: true) == .typing(text))
        #expect(AppDelegate.editUndo(for: text, isAsking: false) == .typing(text))
        #expect(AppDelegate.editUndo(for: date, isAsking: false) == .drink)
        #expect(AppDelegate.editUndo(for: nil, isAsking: false) == .drink)
    }

    /// Le champ apprend que son texte a changé : la question effacée ne part pas.
    @Test func undoTellsTheField() {
        final class Field: NSObject, NSTextViewDelegate {
            let manager = UndoManager()
            var changes = 0
            func undoManager(for view: NSTextView) -> UndoManager? { manager }
            func textDidChange(_ notification: Notification) { changes += 1 }
        }
        let text = NSTextView(), field = Field()
        text.allowsUndo = true
        text.delegate = field
        AppDelegate.undoTyping(in: text)
        #expect(field.changes == 0)
        text.insertText("un café", replacementRange: NSRange(location: 0, length: 0))
        field.changes = 0
        AppDelegate.undoTyping(in: text)
        #expect(text.string.isEmpty && field.changes >= 1)
    }
}
#endif
