//
//  SloshPhysics.swift
//  HydroBar
//
//  L'eau de l'anneau penche avec le téléphone. L'angle de sa surface suit
//  l'inclinaison mesurée par un ressort amorti, avancé à chaque image : la
//  vue reste simple (elle lit un angle) et le comportement se teste ici.
//

import Foundation

struct SloshState: Equatable {
    var angle: Double
    var velocity: Double

    static let rest = SloshState(angle: 0, velocity: 0)
}

enum SloshPhysics {
    /// Inclinaison maximale de la surface, en radians (environ 26°).
    static let maxAngle = 0.45
    static let stiffness = 40.0
    static let damping = 9.0
    /// Au-delà, une image est traitée comme 1/30 s : après une pause, l'eau
    /// reprend où elle était au lieu de sauter.
    static let maxStep = 1.0 / 30
    private static let restAngle = 0.000_5
    private static let restVelocity = 0.005

    static func step(_ state: SloshState, target: Double, dt: Double) -> SloshState {
        let goal = clamp(target.isFinite ? target : 0)
        if isAtRest(state, target: goal) { return SloshState(angle: goal, velocity: 0) }
        let dt = min(max(dt, 0), maxStep)
        let acceleration = stiffness * (goal - state.angle) - damping * state.velocity
        let velocity = state.velocity + acceleration * dt
        let angle = clamp(state.angle + velocity * dt)
        return SloshState(angle: angle, velocity: angle == state.angle + velocity * dt ? velocity : 0)
    }

    /// Sous cette longueur de la gravité dans le plan de l'écran, le
    /// téléphone est considéré à plat : pas d'inclinaison.
    static let flatGravity = 0.15
    /// Au-delà, l'angle compte entièrement ; entre les deux, il s'installe
    /// progressivement, pour ne pas sauter au passage du seuil.
    static let fullGravity = 0.3

    /// L'angle cible de l'eau pour une gravité mesurée (composantes x et y,
    /// en g, dans le repère de l'écran), borné à ±maxAngle. À plat, x et y
    /// tendent vers 0 et leur angle n'a plus de sens : il basculerait au
    /// hasard d'une borne à l'autre. La cible vaut alors 0, puis l'angle
    /// est pondéré entre `flatGravity` et `fullGravity`.
    static func tiltTarget(gravityX: Double, gravityY: Double) -> Double {
        guard gravityX.isFinite, gravityY.isFinite else { return 0 }
        let length = hypot(gravityX, gravityY)
        guard length >= flatGravity else { return 0 }
        let weight = min((length - flatGravity) / (fullGravity - flatGravity), 1)
        return clamp(atan2(gravityX, -gravityY)) * weight
    }

    static func isAtRest(_ state: SloshState, target: Double) -> Bool {
        abs(state.angle - clamp(target)) < restAngle && abs(state.velocity) < restVelocity
    }

    private static func clamp(_ angle: Double) -> Double {
        min(max(angle, -maxAngle), maxAngle)
    }
}
