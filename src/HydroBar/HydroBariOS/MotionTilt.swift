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
/// tremblement ne relance pas l'animation. Tourne à 30 Hz seulement quand
/// on le démarre (écran Aujourd'hui visible et découvert, app active),
/// jamais en mode économie d'énergie : il s'arrête quand ce mode s'allume
/// et reprend quand il s'éteint.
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
    private let motion = CMMotionManager()
    /// Lissage et seuil de réveil : le bruit du capteur et le tremblement de
    /// la main ne changent pas la cible.
    private var filter = TiltFilter()
    /// L'hôte a demandé le gyroscope (start sans stop). Le mode économie
    /// d'énergie peut le couper puis le relancer entre-temps.
    private var isWanted = false
    private var powerObserver: NSObjectProtocol?

    init() {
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
        if ProcessInfo.processInfo.isLowPowerModeEnabled { halt() } else { resume() }
    }

    private func resume() {
        #if DEBUG
        if let tilt = Self.debugTilt {
            target = tilt
            return
        }
        #endif
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive,
              !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
        // 30 Hz suffisent : le ressort de SloshPhysics lisse entre deux mesures.
        motion.deviceMotionUpdateInterval = 1.0 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let gravity = data?.gravity else { return }
            // À plat, la cible est 0 (voir SloshPhysics.tiltTarget).
            let angle = SloshPhysics.tiltTarget(gravityX: gravity.x, gravityY: gravity.y)
            if let next = self.filter.feed(angle) { self.target = next }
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
    }
}
