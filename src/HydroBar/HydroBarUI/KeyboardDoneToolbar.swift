//
//  KeyboardDoneToolbar.swift
//  HydroBar
//
//  Partagé entre les réglages iPhone et l'accueil : le pavé décimal n'a pas de
//  touche Entrée, ce bouton la remplace.
//

#if os(iOS)
import SwiftUI
import UIKit

/// Bouton « OK » au-dessus du pavé numérique, qui n'a pas de touche Entrée :
/// la perte du focus valide la saisie.
struct KeyboardDoneToolbar: ViewModifier {
    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done", comment: "Onboarding navigation")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }
}
#endif
