//
//  TextUndoTests.swift
//  HydroBarTests
//
//  ⌘Z pendant la frappe reste dans le champ : il ne retire pas de boisson.
//

#if os(macOS)
import AppKit
import Testing
@testable import HydroBar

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

    /// Le champ apprend que son texte a changé : la phrase effacée ne reste pas dans l'app.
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
