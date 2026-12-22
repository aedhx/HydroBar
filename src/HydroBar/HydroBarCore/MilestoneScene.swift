//
//  MilestoneScene.swift
//  HydroBarCore
//
//  Où se posent le chiffre, la goutte et l'astre d'une carte de jalon (spec
//  Cartes en feutrine § 1.2). Le chiffre s'arrête au-dessus de la plus haute
//  vague possible et ne touche pas la goutte ; le sourire reste au-dessus de
//  la première vague qui passe devant elle. Pur, vérifié par les tests.
//

import Foundation

struct MilestoneScene: Equatable {
    struct Star: Equatable {
        let x: Double
        let y: Double
        let radius: Double
    }

    /// Cadre du chiffre (ou de l'anneau) : ses proportions sont celles de l'image.
    let numeral: CardRect
    let mascot: CardRect
    /// `nil` pour le premier anneau.
    let star: Star?
    let isNight: Bool

    /// Inclinaison de la goutte, dans le sens des aiguilles d'une montre.
    static let mascotTilt = 8.0
    /// Largeur sur hauteur de l'image de la goutte.
    static let mascotAspect = 644.0 / 916.0
    /// Bas du sourire, en part de la hauteur de l'image (mesuré : 0,871).
    static let smileBottom = 0.88
}

extension Milestone {
    /// Le nom de l'image du chiffre : `FeltNumeral1` (l'anneau), `FeltNumeral7`…
    var numeralAsset: String { "FeltNumeral\(requiredDays ?? 1)" }

    var scene: MilestoneScene {
        switch self {
        case .firstRing:
            MilestoneScene(numeral: CardRect(x: 56, y: 88, width: 520, height: 520),
                           mascot: Self.mascot(x: 634), star: nil, isNight: false)
        case .days7:
            MilestoneScene(numeral: CardRect(x: 80, y: 92, width: 374, height: 516),
                           mascot: Self.mascot(x: 600), star: .init(x: 850, y: 190, radius: 120), isNight: false)
        case .days30:
            MilestoneScene(numeral: CardRect(x: 52, y: 196, width: 640, height: 412),
                           mascot: Self.mascot(x: 690), star: .init(x: 905, y: 150, radius: 92), isNight: false)
        case .days100:
            MilestoneScene(numeral: CardRect(x: 44, y: 206, width: 690, height: 350),
                           mascot: Self.mascot(x: 706), star: .init(x: 905, y: 150, radius: 92), isNight: false)
        case .days365:
            MilestoneScene(numeral: CardRect(x: 40, y: 224, width: 700, height: 306),
                           mascot: Self.mascot(x: 706), star: .init(x: 905, y: 150, radius: 92), isNight: true)
        }
    }

    private static func mascot(x: Double) -> CardRect {
        let height = 500.0
        let top = FeltWaves.highestCrest(FeltWaves.firstInFront) - height * MilestoneScene.smileBottom
        return CardRect(x: x, y: top, width: height * MilestoneScene.mascotAspect, height: height)
    }
}
