//
//  TodayView+Tips.swift
//  HydroBariOS
//
//  L'astuce du moment sous l'anneau (spec 2026-12-21 § 3.2), à part pour
//  garder le corps de `TodayView` sous la limite de longueur du lint.
//

import SwiftUI

extension TodayView {
    /// L'emplacement, dans la vitre. `isCalm` est passé par l'appelant comme
    /// `celebration` l'est à `tipsHost`.
    func tipSlot(isCalm: Bool) -> some View {
        TodayTipSlot(isCalm: isCalm,
                     plateShown: TodayPlates.holdsTips(shown: shownPlate, safetyNoteShown: safetyDisplay.shown != nil)) {
            challengeSheet = .chooser
        }
    }

    /// L'hôte, sur tout l'écran : `celebration` (`shownBurstID`) est privé à TodayView.swift.
    func tipsHost(celebration: Int) -> TodayTipsHost {
        TodayTipsHost(manager: manager, celebration: celebration)
    }
}
