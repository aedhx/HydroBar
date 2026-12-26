//
//  MotionUse.swift
//  HydroBarCore
//
//  À quoi sert le capteur de mouvement, et ce que change le mode économie d'énergie.
//

import Foundation

/// L'anneau reste affiché longtemps : il se repose en économie d'énergie. Le
/// verre « Cul sec ! » s'ouvre exprès, pour quelques secondes : il se boit
/// toujours en penchant, sinon il passe pour cassé.
enum MotionUse {
    case ring, glass

    /// Le capteur tourne-t-il, selon le mode économie d'énergie de l'iPhone ?
    func runs(lowPower: Bool) -> Bool { self == .glass || !lowPower }

    /// Vrai si seul le mode économie d'énergie immobilise l'eau de l'anneau :
    /// Réglages › Apparence le dit alors.
    static func explainsStillRing(lowPower: Bool, reduceMotion: Bool) -> Bool {
        !MotionUse.ring.runs(lowPower: lowPower) && !reduceMotion
    }
}
