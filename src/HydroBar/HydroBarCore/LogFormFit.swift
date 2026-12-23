//
//  LogFormFit.swift
//  HydroBarCore
//
//  Les mesures du formulaire du journal sur iPhone, partagées entre les vues
//  et le test qui y fait tenir les neuf langues.
//

import Foundation

enum LogFormFit {
    /// Du bord de l'écran à la vitre de la feuille, de la vitre au contenu
    /// d'une ligne, puis du bord du formulaire à ses champs, de chaque côté.
    static let sheetMargin: CGFloat = 16
    static let rowInset: CGFloat = 18
    static let panelPadding: CGFloat = 14
    static let screenMargin = sheetMargin + rowInset + panelPadding

    /// Corps des libellés et des boutons, à la taille de texte d'origine.
    static let fontSize: CGFloat = 16
    /// Marge du texte d'un bouton, de chaque côté, et sa réduction permise.
    static let buttonPadding: CGFloat = 20
    static let minimumButtonScale: CGFloat = 0.6

    /// Largeur des champs pour un écran.
    static func room(screenWidth: CGFloat) -> CGFloat {
        screenWidth - 2 * screenMargin
    }
}
