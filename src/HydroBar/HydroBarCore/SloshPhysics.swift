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
    /// Seuils de repos : bien en deçà du seuil de réveil de `TiltFilter`
    /// (0,018 rad), et invisibles (0,06° et 0,6°/s). Après un réveil, le
    /// ressort s'y pose en une demi-seconde environ, puis l'animation s'arrête.
    static let restAngle = 0.001
    static let restVelocity = 0.01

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

/// Filtre la cible d'inclinaison venue du gyroscope avant de la donner au
/// ressort. Le tremblement d'une main dépasse 0,2° : sans filtre, chaque
/// mesure réveillait l'animation de l'eau, téléphone tenu immobile.
/// Un lissage exponentiel (`smoothing`) gomme le tremblement, puis la cible
/// publiée ne change qu'au-delà de `wakeThreshold` (environ 1°).
///
/// Ce seuil laissait l'eau penchée : le dernier réveil publie une valeur
/// encore en chemin, et la mesure lissée finit sa course dans la zone morte
/// (téléphone posé à plat, cible restée à près de 1°). Quand la mesure lissée
/// s'immobilise (`stillness`), le filtre publie donc sa valeur une fois,
/// après un réveil ou si elle s'est écartée de plus de `settleTolerance`.
/// Le tremblement d'une main reste sous ce dernier seuil : il ne réveille
/// toujours rien.
struct TiltFilter: Equatable {
    /// Écart minimal entre la mesure lissée et la cible publiée pour la
    /// changer, en radians.
    static let wakeThreshold = 0.018
    /// Poids de la nouvelle mesure dans le lissage exponentiel.
    static let smoothing = 0.15
    /// Sous ce pas entre deux mesures lissées, la mesure est immobile. Le
    /// lissage n'avance plus que de 15 % de l'écart : il reste alors moins
    /// de 0,0007 rad (0,04°) à parcourir.
    static let stillness = 0.000_1
    /// Écart dans la zone morte qui mérite une dernière publication sans
    /// réveil préalable (lente dérive). Au-dessus du tremblement lissé d'une
    /// main (environ 0,0013 rad, soit 0,0027 d'un extrême à l'autre), bien
    /// en dessous du seuil de réveil.
    static let settleTolerance = 0.004

    private(set) var published = 0.0
    private var smoothed: Double?
    /// Un réveil a publié une valeur en chemin : la position finale reste à
    /// publier quand la mesure lissée s'immobilise.
    private var needsSettle = false

    /// Reçoit une mesure et renvoie la nouvelle cible à publier, ou nil si
    /// elle ne change pas. La première mesure amorce le lissage.
    mutating func feed(_ measured: Double) -> Double? {
        let value = measured.isFinite ? measured : 0
        let previous = smoothed
        let next = previous.map { $0 + Self.smoothing * (value - $0) } ?? value
        smoothed = next
        if abs(next - published) > Self.wakeThreshold {
            published = next
            needsSettle = true
            return next
        }
        // Immobile dans la zone morte : la valeur exacte, une seule fois.
        guard let previous, abs(next - previous) < Self.stillness,
              needsSettle || abs(next - published) > Self.settleTolerance else { return nil }
        needsSettle = false
        // Le lissage n'a pas fini sa course (il reste jusqu'à 5,7e-4 rad) :
        // on publie la cible qu'il rejoint, prolongée d'après son dernier pas.
        let target = next + (next - previous) * (1 - Self.smoothing) / Self.smoothing
        guard target != published else { return nil }
        published = target
        return target
    }

    /// Gyroscope coupé : l'eau revient à plat et le lissage repart de zéro.
    mutating func reset() {
        published = 0
        smoothed = nil
        needsSettle = false
    }
}
