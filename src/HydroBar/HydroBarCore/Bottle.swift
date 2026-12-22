//
//  Bottle.swift
//  HydroBar
//
//  Mode gourde : beaucoup de gens boivent au bureau dans une gourde remplie le
//  matin. Plutôt que de convertir « la moitié de ma gourde » en millilitres, on
//  note son niveau — un quart, la moitié, trois quarts, finie — et HydroBar
//  enregistre la différence.
//
//  Le niveau se déduit du journal (les prises marquées avec le numéro de la
//  gourde du jour) : annuler une prise fait redescendre la gourde, sans état à
//  maintenir en parallèle. Pur.
//

import Foundation

enum Bottle {
    /// Bornes de la contenance réglable, en ml.
    static let capacityRange: ClosedRange<Double> = 100...3_000
    static let defaultCapacityMl: Double = 750
    /// Niveaux proposés : un quart, la moitié, trois quarts, finie.
    static let marks: [Double] = [0.25, 0.5, 0.75, 1]

    /// Volume déjà bu dans la gourde `bottle` du jour `day` : le niveau d'une
    /// gourde est physique, le coefficient n'y change rien.
    static func drunkMl(events: [IntakeEvent], bottle: Int, on day: Date, calendar: Calendar) -> Double {
        events
            .filter { $0.bottle == bottle && calendar.isDate($0.date, inSameDayAs: day) }
            .totalVolumeMl
    }

    /// Quantité à enregistrer pour atteindre `fraction` de la gourde ; `nil`
    /// si ce niveau est déjà atteint.
    static func amountToReach(fraction: Double, drunkMl: Double, capacityMl: Double) -> Double? {
        let delta = (fraction * capacityMl - drunkMl).rounded()
        return delta >= 1 ? delta : nil
    }

    /// Finie aussi quand il ne reste rien à noter : les prises sont arrondies
    /// au ml, et 118 ml dans une gourde de 4 oz ne font que 99,8 %.
    static func isFinished(drunkMl: Double, capacityMl: Double) -> Bool {
        guard capacityMl > 0 else { return false }
        return drunkMl / capacityMl >= 0.999 || amountToReach(fraction: 1, drunkMl: drunkMl, capacityMl: capacityMl) == nil
    }

    /// Finie sous l'ancienne contenance, plus sous la nouvelle : ses premiers
    /// niveaux seraient « déjà atteints », il faut une gourde neuve.
    static func isOutgrown(drunkMl: Double, from oldCapacityMl: Double, to newCapacityMl: Double) -> Bool {
        isFinished(drunkMl: drunkMl, capacityMl: oldCapacityMl) && !isFinished(drunkMl: drunkMl, capacityMl: newCapacityMl)
    }

    /// Le numéro noté aujourd'hui, ou un plus grand déjà dans le journal (autre
    /// appareil, notification).
    static func current(stored: Int, events: [IntakeEvent], on day: Date, calendar: Calendar) -> Int {
        let logged = events.filter { calendar.isDate($0.date, inSameDayAs: day) }.compactMap(\.bottle).max() ?? 1
        return max(stored, logged, 1)
    }

    /// Prise à noter pour atteindre `fraction`. Une gourde finie laisse place à
    /// la suivante ; `nil` si le niveau est déjà atteint.
    static func next(toward fraction: Double, bottle: Int, drunkMl: Double,
                     capacityMl: Double) -> (bottle: Int, amountMl: Double)? {
        let finished = isFinished(drunkMl: drunkMl, capacityMl: capacityMl)
        let drunk = finished ? 0 : drunkMl
        guard let amount = amountToReach(fraction: fraction, drunkMl: drunk, capacityMl: capacityMl) else { return nil }
        return (finished ? bottle + 1 : bottle, amount)
    }
}
