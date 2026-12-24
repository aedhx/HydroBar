//
//  AppDelegate+EditUndo.swift
//  HydroBar
//
//  ⌘Z du menu Édition : le texte pendant la frappe, sinon la dernière boisson.
//

import AppKit

extension AppDelegate {
    /// ⌘Z : pendant la frappe, il corrige le texte, comme partout. Sans rien à
    /// y défaire, il ne fait rien : jamais une boisson retirée derrière le champ.
    @objc func performEditUndo() {
        guard let text = Self.editedText(in: NSApp.keyWindow?.firstResponder) else { return performUndo() }
        Self.undoTyping(in: text)
    }

    /// `undo()` corrige l'éditeur sans prévenir le champ : la question effacée à
    /// l'écran resterait dans l'app, prête à partir.
    static func undoTyping(in text: NSTextView) {
        guard let undoManager = text.undoManager, undoManager.canUndo else { return }
        undoManager.undo()
        text.didChangeText()
    }

    static func editedText(in responder: NSResponder?) -> NSTextView? {
        guard let text = responder as? NSTextView, text.isEditable else { return nil }
        return text
    }
}
