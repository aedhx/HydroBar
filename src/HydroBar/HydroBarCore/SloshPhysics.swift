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

/// Un pas du ressort : le nouvel état, et le choc contre le bord s'il y en
/// a un (force 0…1), pour l'haptique.
struct SloshStep: Equatable {
    var state: SloshState
    var impact: Double?
}

enum SloshPhysics {
    /// Inclinaison maximale de la surface dans l'anneau, en radians (environ 34°).
    static let maxAngle = 0.6
    static let stiffness = 40.0
    /// Amortissement réduit (rapport ≈ 0,32) : l'eau rebondit deux ou trois
    /// fois avant de se poser (spec Sensations § 3.2).
    static let damping = 4.0
    /// Au-delà, une image est traitée comme 1/30 s : après une pause, l'eau
    /// reprend où elle était au lieu de sauter.
    static let maxStep = 1.0 / 30
    /// Seuils de repos : bien en deçà du seuil de réveil de `TiltFilter`
    /// (0,007 rad), et invisibles (0,03° et 0,6°/s).
    static let restAngle = 0.000_5
    static let restVelocity = 0.01
    /// Vitesse minimale (rad/s) d'une arrivée en butée pour compter comme un
    /// choc contre le bord, et vitesse d'un choc de force 1.
    static let impactVelocity = 0.6
    static let fullImpactVelocity = 3.0

    static func step(_ state: SloshState, target: Double, dt: Double) -> SloshState {
        advance(state, target: target, dt: dt).state
    }

    /// Avance le ressort d'un pas. `impulse` (rad/s) s'ajoute d'abord à la
    /// vitesse : une secousse. `limit` borne l'angle (l'anneau : `maxAngle` ;
    /// le verre penche jusqu'à π/2). Une butée rapide renvoie un choc.
    static func advance(_ state: SloshState, target: Double, impulse: Double = 0,
                        dt: Double, limit: Double = maxAngle) -> SloshStep {
        let goal = clamp(target.isFinite ? target : 0, limit: limit)
        let kick = impulse.isFinite ? impulse : 0
        if kick == 0, isAtRest(state, target: goal, limit: limit) {
            return SloshStep(state: SloshState(angle: goal, velocity: 0), impact: nil)
        }
        let dt = min(max(dt, 0), maxStep)
        let startVelocity = state.velocity + kick
        let acceleration = stiffness * (goal - state.angle) - damping * startVelocity
        let velocity = startVelocity + acceleration * dt
        let free = state.angle + velocity * dt
        let angle = clamp(free, limit: limit)
        guard angle != free else {
            return SloshStep(state: SloshState(angle: angle, velocity: velocity), impact: nil)
        }
        let speed = abs(velocity)
        let impact = speed >= impactVelocity ? min(speed / fullImpactVelocity, 1) : nil
        return SloshStep(state: SloshState(angle: angle, velocity: 0), impact: impact)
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

    static func isAtRest(_ state: SloshState, target: Double, limit: Double = maxAngle) -> Bool {
        abs(state.angle - clamp(target, limit: limit)) < restAngle && abs(state.velocity) < restVelocity
    }

    /// Le ressort au repos et les vagues calmes : l'animation peut s'arrêter.
    static func isSettled(_ state: SloshState, target: Double, energy: WaveEnergy) -> Bool {
        isAtRest(state, target: target) && energy.isCalm
    }

    /// Vitesse de l'ondulation, en rad/s : 0,4 au calme, jusqu'à 1,2 quand
    /// l'eau bouge (vitesse ≥ `calmVelocity`), plus 0,8 × l'énergie des vagues.
    static let idleWaveRate = 0.4
    static let activeWaveRate = 1.2
    static let energyWaveRate = 0.8
    static let calmVelocity = 0.3

    static func waveRate(velocity: Double, energy: Double) -> Double {
        let agitation = velocity.isFinite ? min(abs(velocity) / calmVelocity, 1) : 0
        let boost = energy.isFinite ? min(max(energy, 0), 1) : 0
        return idleWaveRate + (activeWaveRate - idleWaveRate) * agitation + energyWaveRate * boost
    }

    private static func clamp(_ angle: Double, limit: Double = maxAngle) -> Double {
        min(max(angle, -limit), limit)
    }
}

/// Filtre la cible d'inclinaison venue du gyroscope avant de la donner au
/// ressort. Le tremblement d'une main dépasse 0,2° : sans filtre, chaque
/// mesure réveillait l'animation de l'eau, téléphone tenu immobile.
/// Un lissage exponentiel (`smoothing`) gomme le tremblement, puis la cible
/// publiée ne change qu'au-delà de `wakeThreshold` (environ 0,4°).
///
/// Ce seuil laissait l'eau penchée : le dernier réveil publie une valeur
/// encore en chemin, et la mesure lissée finit sa course dans la zone morte
/// (téléphone posé à plat, cible restée à près de 1°). Quand la mesure lissée
/// s'immobilise (`stillness`), le filtre publie donc sa valeur une fois,
/// après un réveil ou si elle s'est écartée de plus de `settleTolerance`.
/// Les tests vérifient qu'une main tenue immobile ne réveille pas l'eau et
/// qu'une inclinaison d'un demi-degré la réveille.
struct TiltFilter: Equatable {
    /// Écart minimal entre la mesure lissée et la cible publiée pour la
    /// changer, en radians (environ 0,4°, spec Sensations § 3.2).
    static let wakeThreshold = 0.007
    /// Poids de la nouvelle mesure dans le lissage exponentiel (mesures à 60 Hz).
    /// Ramené de 0,35 à 0,25 : à 0,35, le tremblement d'une main réveillait l'eau.
    static let smoothing = 0.25
    /// Sous ce pas entre deux mesures lissées, la mesure est immobile. Le
    /// lissage n'avance que de `smoothing` de l'écart à chaque mesure : il
    /// reste alors moins de 0,0004 rad à parcourir.
    static let stillness = 0.000_1
    /// Écart dans la zone morte qui mérite une dernière publication sans
    /// réveil préalable (lente dérive). Bien en dessous du seuil de réveil.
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
        // Le lissage n'a pas fini sa course (il reste jusqu'à 3e-4 rad) :
        // le réglage final d'un seul coup se cale sur la mesure brute.
        let target = value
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

/// L'énergie des vagues soulevée par les secousses, 0…1 (spec Sensations
/// § 3.3). Chaque mesure d'accélération au-delà du bruit en ajoute ; elle
/// retombe de moitié toutes les `halfLife` secondes. Elle agrandit les
/// vagues (`amplitudeScale`) et accélère l'ondulation.
struct WaveEnergy: Equatable {
    /// Bruit du capteur, en g : en dessous, rien.
    static let noise = 0.05
    static let gain = 0.8
    static let halfLife = 1.2
    /// Sous ce niveau, les vagues sont calmes : l'animation peut s'arrêter.
    static let restLevel = 0.01
    /// Vitesse angulaire (rad/s) donnée par g d'accélération latérale.
    static let impulsePerG = 1.2

    private(set) var value = 0.0

    var isCalm: Bool { value < Self.restLevel }
    /// Hauteur des vagues : 1 au calme, jusqu'à 2,5.
    var amplitudeScale: Double { 1 + 1.5 * value }

    /// L'énergie apportée par une mesure (accélération utilisateur, en g,
    /// dans le plan de l'écran).
    static func energy(accelerationX x: Double, accelerationY y: Double) -> Double {
        guard x.isFinite, y.isFinite else { return 0 }
        return gain * max(0, hypot(x, y) - noise)
    }

    /// La poussée sur l'eau (rad/s) : elle part à l'opposé du geste.
    static func impulse(accelerationX x: Double) -> Double {
        guard x.isFinite, abs(x) > noise else { return 0 }
        return -impulsePerG * x
    }

    mutating func add(_ amount: Double) {
        guard amount.isFinite else { return }
        value = min(max(value + amount, 0), 1)
    }

    mutating func decay(dt: Double) {
        guard dt.isFinite, dt > 0 else { return }
        value *= pow(0.5, dt / Self.halfLife)
        if value < Self.restLevel / 100 { value = 0 }
    }
}
