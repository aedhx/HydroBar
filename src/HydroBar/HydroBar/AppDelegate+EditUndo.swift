//
//  AppDelegate+EditUndo.swift
//  HydroBar
//
//  ⌘Z du menu Édition : le texte pendant la frappe, sinon la dernière boisson.
//

import AppKit

extension AppDelegate {
    /// ⌘Z : dans un champ de texte, il corrige le texte, comme partout, et ne fait
    /// rien s'il n'y a rien à y défaire. Il ne retire jamais une boisson pendant la frappe.
    @objc func performEditUndo() {
        if let text = Self.editedText(in: NSApp.keyWindow?.firstResponder) {
            Self.undoTyping(in: text)
        } else {
            performUndo()
        }
    }

    /// `undo()` corrige l'éditeur sans prévenir le champ : la phrase effacée à
    /// l'écran resterait dans l'app.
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
