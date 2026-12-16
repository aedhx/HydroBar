//
//  HapticPattern+CoreHaptics.swift
//  HydroBariOS
//
//  Traduit un motif du Core en CHHapticPattern.
//

import CoreHaptics

extension HapticPattern {
    func coreHapticsPattern() throws -> CHHapticPattern {
        let hapticEvents = events.map { event -> CHHapticEvent in
            let parameters = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(event.intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(event.sharpness)),
            ]
            switch event.kind {
            case .transient:
                return CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: event.time)
            case .continuous:
                return CHHapticEvent(eventType: .hapticContinuous, parameters: parameters,
                                     relativeTime: event.time, duration: event.duration)
            }
        }
        var curves: [CHHapticParameterCurve] = []
        if !intensityCurve.isEmpty {
            let points = intensityCurve.map {
                CHHapticParameterCurve.ControlPoint(relativeTime: $0.time, value: Float($0.value))
            }
            curves.append(CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: points, relativeTime: 0))
        }
        return try CHHapticPattern(events: hapticEvents, parameterCurves: curves)
    }
}
