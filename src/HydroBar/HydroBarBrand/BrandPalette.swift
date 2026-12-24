//
//  BrandPalette.swift
//  HydroBarBrand
//
//  Les couleurs, dégradés et courbes du site (§ 3 de la spec). Chaque jeton
//  porte sa valeur du Verre, puis son rôle dans la Feutrine (`FeltPalette`) :
//  il se résout au dessin selon le thème et l'apparence (`FeltTrait`).
//

import SwiftUI

enum Brand {
    static let water = Color(red: 10 / 255, green: 132 / 255, blue: 1).felt(\.water)  // #0a84ff
    static let waterLight = Color(red: 100 / 255, green: 210 / 255, blue: 1).felt(\.accent)  // #64d2ff
    static let goal = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255).felt(\.goal)  // #30d158
    static let goalLight = Color(red: 102 / 255, green: 212 / 255, blue: 207 / 255).felt(\.goalLight)  // #66d4cf
    /// Les barres et les cases du tableau de bord : les teintes du Verre, plus vives que les textes sous la Feutrine.
    static let barWater = Color(red: 100 / 255, green: 210 / 255, blue: 1).felt(\.barWater)
    static let barGoal = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255).felt(\.barGoal)
    static let barBeyond = Color(red: 102 / 255, green: 212 / 255, blue: 207 / 255).felt(\.barBeyond)
    static let action = Color(red: 0, green: 104 / 255, blue: 214 / 255).felt(\.action)  // #0068d6
    static let actionPressed = Color(red: 0, green: 94 / 255, blue: 194 / 255).felt(\.actionPressed)  // #005ec2
    static let waterTint = Color(red: 10 / 255, green: 132 / 255, blue: 1).opacity(0.25).felt(\.key)
    static let waterTintStrong = Color(red: 10 / 255, green: 132 / 255, blue: 1).opacity(0.4).felt(\.keyStrong)
    static let track = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255).opacity(0.3).felt(\.rail)
    static let matDark = Color(red: 24 / 255, green: 26 / 255, blue: 33 / 255).opacity(0.62).felt(\.card)
    static let matDeep = Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.72).felt(\.card)
    static let matGoal = Color(red: 14 / 255, green: 40 / 255, blue: 30 / 255).opacity(0.66).felt(\.card)
    static let plate = Color(red: 48 / 255, green: 50 / 255, blue: 60 / 255).opacity(0.66).felt(\.plate)
    static let glassControl = Color.white.opacity(0.14).felt(\.control)
    /// Le petit écran dessiné dans l'accueil.
    static let miniature = Color.black.opacity(0.35).felt(\.card)
    /// La pastille de la série : une vitre, ou la feutrine jaune.
    static let chip = Color.white.opacity(0.14).felt(\.plate)
    static let labelOnDark = Color.white.felt(\.ink)
    static let labelOnDark2 = Color(red: 201 / 255, green: 214 / 255, blue: 238 / 255).felt(\.ink2)  // #c9d6ee
    static let fill = Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.32).felt(\.well)

    /// Texte et icône sur une pièce pleine (`action`, disque d'une boisson) : blanc dans les deux thèmes.
    static let labelOnAction = Color.white
    /// La coche sur le vert de l'objectif.
    static let labelOnGoal = Color.white.felt(\.onGoal)
    /// L'icône d'une plaque, sur sa pastille de feutrine.
    static let labelOnBadge = Color.white.felt(\.onBadge)
    /// Texte secondaire posé à même le fond de l'écran, hors de toute carte.
    static let labelOnSky2 = Color(red: 201 / 255, green: 214 / 255, blue: 238 / 255).felt(\.skyInk2)
    /// Lien posé à même le fond de l'écran.
    static let linkOnSky = Color(red: 100 / 255, green: 210 / 255, blue: 1).felt(\.skyAccent)
    /// Bouton rond posé à même le fond de l'écran : une vitre, ou une pièce de feutrine.
    static let skyControl = Color.white.opacity(0.14).felt(\.skyControl)
    /// Le trou de l'anneau du Verre, au-dessus de l'eau.
    static let ringHole = Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.72 * 0.5)
    /// Posé sur l'eau : les points de page, au-dessus de la mer.
    static let labelOnWater = Color.white.felt(\.onWater)
    /// Le repère d'allure de l'anneau du Verre.
    static let paceTick = Color.white.opacity(0.85)
    /// Le trait d'eau qui monte dans le bouton « Maintenir pour ajouter ».
    static let waterLine = Color(red: 100 / 255, green: 210 / 255, blue: 1).felt(day: 0x8FD0F7, night: 0x8FD0F7)
    /// La paroi du verre « Cul sec » du Verre.
    static let glassWall = Color.white.opacity(0.55)
    static let warning = Color.orange.felt(\.warning)

    // Voiles blancs posés sur la vitre sombre. Sous la Feutrine : un voile
    // d'encre le jour, de crème la nuit. Certains ont la même valeur
    // sans avoir le même rôle : chacun garde son nom pour pouvoir changer seul.
    /// Liseré d'une vitre, filet intérieur de 1 pt (`cardSurface`, vitre plate des widgets).
    static let rim = Color.white.opacity(0.12).felt(\.rim)
    /// Filet séparateur de 1 pt : pied de page d'une vitre, lignes du journal.
    static let hairline = Color.white.opacity(0.12).felt(\.hairline)
    /// Liseré d'une touche du site : presets, appui long, bouton principal, pastille du jour.
    static let keyRim = Color.white.opacity(0.14).felt(\.keyRim)
    /// Liseré d'un contrôle en verre (`glassControl`) : boutons ronds, capsules, « Back ».
    static let glassControlRim = Color.white.opacity(0.22).felt(\.controlRim)
    /// Plaque claire posée dans une vitre : bouteille, cartes de l'accueil.
    static let inset = Color.white.opacity(0.06).felt(\.inset)
    /// Fond d'une pastille secondaire, plus discret que `glassControl` : « Undo », « Cancel ».
    static let pillFill = Color.white.opacity(0.12).felt(\.pill)
    /// Case d'un jour sans eau : heatmap des statistiques, bande des 7 jours du widget.
    static let emptyCell = Color.white.opacity(0.1).felt(\.emptyCell)

    static let waterGradient = LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let goalGradient = LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Courbe des transitions du site, cubic-bezier(.16, 1, .3, 1).
    static func uiCurve(_ duration: Double) -> Animation { .timingCurve(0.16, 1, 0.3, 1, duration: duration) }
    /// Ressort des objets de l'app : l'eau, la pastille ✓, une touche.
    static let springy = Animation.spring(response: 0.45, dampingFraction: 0.72)
}
