//
//  FeltWaves.swift
//  HydroBarCore
//
//  Les vagues des cartes de partage (spec Cartes en feutrine § 1.3) : une par
//  jour, les 7 derniers jours, du plus ancien au plus récent. L'amplitude
//  suit la part d'objectif atteinte. Même entrée, même dessin : aucun hasard.
//  Repère des cartes : 1 080 × 1 350, un point par pixel. Pur.
//

import Foundation

enum FeltCard {
    static let width = 1080.0
    static let height = 1350.0
}

/// Un cadre dans le repère des cartes. Core compile avec Foundation seule, où
/// `CGRect` n'a ni initialiseur ni géométrie ; FeltKit fait le pont.
struct CardRect: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var midX: Double { x + width / 2 }
    var midY: Double { y + height / 2 }
    var maxX: Double { x + width }
    var maxY: Double { y + height }

    func intersects(_ other: CardRect) -> Bool {
        x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
    }
}

/// Une ligne d'eau : deux sinus, le second plus court et plus faible.
struct FeltWave: Equatable {
    let baseline: Double
    let amplitude: Double
    let wavelength: Double
    let phase: Double

    /// Le plus loin que la ligne s'écarte de `baseline`.
    var reach: Double { amplitude * 1.22 }

    func y(at x: Double) -> Double {
        baseline
            + sin(x / wavelength + phase) * amplitude
            + sin(x / (wavelength * 0.47) + phase * 2) * amplitude * 0.22
    }
}

enum FeltWaves {
    static let count = 7
    /// La goutte flotte derrière les vagues de rang 3 et plus.
    static let firstInFront = 3

    private static let firstBaseline = 700.0
    private static let spacing = 60.0
    /// Un jour à l'objectif monte de 30 et gonfle de 32 ; un jour sans prise
    /// garde 6 : une vague presque plate, jamais un trou.
    private static let rise = 30.0
    private static let calm = 6.0
    private static let swell = 32.0

    /// La part d'objectif atteinte, de 0 à 1. Sans objectif, 0.
    static func share(amountMl: Double, targetMl: Double) -> Double {
        guard targetMl > 0, amountMl.isFinite else { return 0 }
        return min(max(amountMl / targetMl, 0), 1)
    }

    /// La part d'objectif d'un jour donné. La journée en cours fait foi plutôt
    /// que son entrée d'historique ; un autre jour prend sa dernière entrée, et
    /// vaut 0 s'il est absent du journal.
    static func share(on day: Date, history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> Double {
        if calendar.isDate(day, inSameDayAs: today.date) {
            return share(amountMl: today.amountMl, targetMl: today.targetMl)
        }
        guard let entry = history.last(where: { calendar.isDate($0.date, inSameDayAs: day) }) else { return 0 }
        return share(amountMl: entry.amountMl, targetMl: entry.targetMl)
    }

    /// Les parts des 7 derniers jours, aujourd'hui en dernier.
    static func shares(history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> [Double] {
        (0..<count).reversed().map { offset -> Double in
            guard let day = DayMath.day(-offset, after: today.date, calendar: calendar) else { return 0 }
            return share(on: day, history: history, today: today, calendar: calendar)
        }
    }

    /// Sept vagues, quel que soit le nombre de parts reçues : les plus
    /// anciennes manquantes valent 0, les parts en trop sont ignorées.
    static func waves(shares: [Double]) -> [FeltWave] {
        let recent = shares.suffix(count)
        let padded = Array(repeating: 0, count: count - recent.count) + recent
        return padded.enumerated().map { index, share in
            let bounded = min(max(share, 0), 1)
            return FeltWave(baseline: firstBaseline + Double(index) * spacing - bounded * rise,
                            amplitude: calm + bounded * swell,
                            wavelength: 95 + Double(index) * 17,
                            phase: Double(index) * 1.9 + 0.6)
        }
    }

    /// Le point le plus haut que la vague de rang `index` peut atteindre, un
    /// jour à l'objectif : rien d'important ne se pose plus bas.
    static func highestCrest(_ index: Int) -> Double {
        firstBaseline + Double(index) * spacing - rise - (calm + swell) * 1.22
    }
}
