//
//  AppDelegate+EditUndo.swift
//  HydroBar
//
//  ⌘Z du menu Édition : le texte pendant la frappe, sinon la dernière boisson,
//  sauf derrière « Demander ».
//

import AppKit

extension AppDelegate {
    enum EditUndo: Equatable { case typing(NSTextView), drink, nothing }

    /// ⌘Z : dans un champ de texte, il corrige le texte, comme partout, et ne fait
    /// rien s'il n'y a rien à y défaire. « Demander » ouvert, il ne retire jamais une
    /// boisson, cachée derrière le panneau, même quand le foyer est sur la date.
    @objc func performEditUndo() {
        switch Self.editUndo(for: NSApp.keyWindow?.firstResponder, isAsking: AppNavigation.shared.isAsking) {
        case .typing(let text): Self.undoTyping(in: text)
        case .drink: performUndo()
        case .nothing: break
        }
    }

    static func editUndo(for responder: NSResponder?, isAsking: Bool) -> EditUndo {
        if let text = editedText(in: responder) { return .typing(text) }
        return isAsking ? .nothing : .drink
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
