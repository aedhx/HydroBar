//
//  GatedSensoryFeedback.swift
//  HydroBarUI
//
//  `sensoryFeedback` qui se tait quand « Vibrations » est coupé dans les
//  Réglages de l'iPhone (spec Sensations § 5.5).
//

#if os(iOS)
import SwiftUI

extension View {
    func gatedSensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T,
                                            condition: ((T, T) -> Bool)? = nil) -> some View {
        sensoryFeedback(feedback, trigger: trigger) { old, new in
            HapticSettings.isEnabled(.standard) && (condition?(old, new) ?? true)
        }
    }
}
#endif
