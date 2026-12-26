//
//  MotionTilt.swift
//  HydroBariOS
//
//  L'inclinaison du téléphone vue par l'eau de l'anneau.
//

import CoreMotion
import Foundation

/// L'inclinaison du téléphone vue par l'eau de l'anneau : l'angle de la
/// gravité dans le plan de l'écran, borné, puis filtré par `TiltFilter`
/// (lissage et seuil de réveil d'environ 1°) : téléphone tenu en main, le
/// tremblement ne relance pas l'animation. Ne tourne que quand
/// on le démarre (écran Aujourd'hui visible et découvert, app active). En
/// mode économie d'énergie, celui de l'anneau s'arrête et reprend quand ce
/// mode s'éteint ; celui du verre « Cul sec ! » continue (voir `MotionUse`).
///
/// Mesures à 60 Hz : en plus de l'inclinaison, il relève les secousses
/// (accélération de l'utilisateur, accumulée jusqu'à la lecture par la
/// boucle d'animation) et garde la gravité pour le verre.
///
/// Le simulateur n'a pas de gyroscope : `isDeviceMotionAvailable` y est faux
/// et `target` reste à 0. Le signe de l'angle (l'eau doit rester à
/// l'horizontale quand on penche le téléphone) se vérifie sur appareil lors
/// de la recette.
///
/// En Debug, l'argument de lancement `-HBTilt <radians>` (par exemple
/// `xcrun simctl launch <appareil> com.adxcool.HydroBar -HBTilt 0.3`) remplace
/// le gyroscope par une cible fixe, pour voir l'eau penchée au simulateur.
final class MotionTilt: ObservableObject {
    @Published private(set) var target: Double = 0
    /// Une secousse attend d'être lue par la boucle d'animation : réveille
    /// l'eau au repos. Ne passe à vrai qu'une fois jusqu'à la lecture.
    @Published private(set) var hasPendingShake = false
    /// Des mesures arrivent (ou la cible de debug) : le verre se boit en penchant.
    @Published private(set) var isLive = false
    /// Dernière gravité mesurée (g, repère de l'appareil). Non publiée : elle
    /// change 60 fois par seconde et se lit à chaque image.
    private(set) var gravity = Gravity(x: 0, y: -1, z: 0)
    private var pendingImpulse = 0.0
    private var pendingEnergy = 0.0

    struct Gravity: Equatable {
        var x: Double
        var y: Double
        var z: Double
    }

    /// Les secousses accumulées depuis la dernière image, remises à zéro.
    func consumeShake() -> (impulse: Double, energy: Double) {
        let shake = (impulse: pendingImpulse, energy: pendingEnergy)
        pendingImpulse = 0
        pendingEnergy = 0
        if hasPendingShake { hasPendingShake = false }
        return shake
    }

    private let motion = CMMotionManager()
    /// Lissage et seuil de réveil : le bruit du capteur et le tremblement de
    /// la main ne changent pas la cible.
    private var filter = TiltFilter()
    /// L'hôte a demandé le gyroscope (start sans stop). Le mode économie
    /// d'énergie peut le couper puis le relancer entre-temps.
    private var isWanted = false
    private var powerObserver: NSObjectProtocol?
    private let use: MotionUse

    init(use: MotionUse) {
        self.use = use
        powerObserver = NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            self?.powerStateDidChange()
        }
    }

    deinit {
        motion.stopDeviceMotionUpdates()
        if let powerObserver { NotificationCenter.default.removeObserver(powerObserver) }
    }

    func start() {
        isWanted = true
        resume()
    }

    func stop() {
        isWanted = false
        halt()
    }

    private func powerStateDidChange() {
        guard isWanted else { return }
        #if DEBUG
        // La cible fixe de `-HBTilt` ne dépend pas du gyroscope : le mode
        // économie d'énergie ne doit pas la remettre à plat.
        if Self.debugTilt != nil { return }
        #endif
        if use.runs(lowPower: LowPowerMode.isOn) { resume() } else { halt() }
    }

    private func resume() {
        #if DEBUG
        if let tilt = Self.debugTilt {
            target = tilt
            isLive = true
            return
        }
        #endif
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive,
              use.runs(lowPower: LowPowerMode.isOn) else { return }
        // 60 Hz : les secousses sont brèves ; le ressort lisse entre deux mesures.
        motion.deviceMotionUpdateInterval = 1.0 / 60
        isLive = true
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            let gravity = data.gravity
            self.gravity = Gravity(x: gravity.x, y: gravity.y, z: gravity.z)
            // À plat, la cible est 0 (voir SloshPhysics.tiltTarget).
            let angle = SloshPhysics.tiltTarget(gravityX: gravity.x, gravityY: gravity.y)
            if let next = self.filter.feed(angle) { self.target = next }
            let acceleration = data.userAcceleration
            let energy = WaveEnergy.energy(accelerationX: acceleration.x, accelerationY: acceleration.y)
            let impulse = WaveEnergy.impulse(accelerationX: acceleration.x)
            guard energy > 0 || impulse != 0 else { return }
            self.pendingEnergy += energy
            self.pendingImpulse += impulse
            if !self.hasPendingShake { self.hasPendingShake = true }
        }
    }

    #if DEBUG
    /// `-HBTilt <radians>`, borné ; nil sans l'argument.
    private static var debugTilt: Double? {
        guard UserDefaults.standard.object(forKey: "HBTilt") != nil else { return nil }
        return min(max(UserDefaults.standard.double(forKey: "HBTilt"), -SloshPhysics.maxAngle), SloshPhysics.maxAngle)
    }
    #endif

    private func halt() {
        motion.stopDeviceMotionUpdates()
        filter.reset()
        if target != 0 { target = 0 }
        pendingImpulse = 0
        pendingEnergy = 0
        if hasPendingShake { hasPendingShake = false }
        if isLive { isLive = false }
        gravity = Gravity(x: 0, y: -1, z: 0)
    }
}

/// Le mode économie d'énergie de l'iPhone. En Debug, `-HBLowPower YES` le
/// simule : le simulateur ne l'a pas.
enum LowPowerMode {
    static var isOn: Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "HBLowPower") { return true }
        #endif
        return ProcessInfo.processInfo.isLowPowerModeEnabled
    }
}
