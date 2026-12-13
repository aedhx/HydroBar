//
//  MotionTilt.swift
//  HydroBariOS
//
//  L'inclinaison du téléphone vue par l'eau de l'anneau.
//

import CoreMotion
import Foundation

/// L'inclinaison du téléphone vue par l'eau de l'anneau : l'angle de la
/// gravité dans le plan de l'écran, borné. Tourne à 60 Hz seulement quand
/// on le démarre (écran Aujourd'hui visible, app active), jamais en mode
/// économie d'énergie.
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
    /// En deçà, une nouvelle mesure ne change pas la cible : le bruit du
    /// capteur, téléphone posé, ne réveille pas l'animation de l'eau.
    private let deadBand = 0.004

    func start() {
        #if DEBUG
        if UserDefaults.standard.object(forKey: "HBTilt") != nil {
            target = Self.clamp(UserDefaults.standard.double(forKey: "HBTilt"))
            return
        }
        #endif
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive,
              !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let gravity = data?.gravity else { return }
            let angle = Self.clamp(atan2(gravity.x, -gravity.y))
            if abs(angle - self.target) > self.deadBand { self.target = angle }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        if target != 0 { target = 0 }
    }

    private static func clamp(_ angle: Double) -> Double {
        min(max(angle, -SloshPhysics.maxAngle), SloshPhysics.maxAngle)
    }
}
