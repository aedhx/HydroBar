//
//  CoachSettingsText.swift
//  HydroBar
//
//  Les textes du réglage « Coach » (spec Coach § A2), communs à la page de
//  l'iPhone et à la carte du Mac.
//

import Foundation

enum CoachSettingsText {
    static var title: String {
        String(localized: "Coach", comment: "Settings section: one gentle tip at a time")
    }

    static func explanation(unit: AppUnit) -> String {
        String(format: String(localized: """
                              The coach looks at what you drank over the last 4 weeks, on this device, \
                              and gives one tip at a time on Today. \
                              Never more than %@, and nothing in the last two hours of your active hours.
                              """,
                              comment: "Coach settings: what it does, in two sentences; %@ is an amount (30 cl)"),
               unit.format(ml: Coach.maxAmountMl(in: unit)))
    }

    /// Sous l'interrupteur, pendant une pause de la série ou des congés.
    static var pausedNote: String {
        String(localized: "The coach stays quiet during your pause or time off, then resumes.",
               comment: "Coach settings, under the toggle, while a streak pause or time off is running")
    }

    static var medicalNote: String {
        String(localized: "The coach stays quiet, because you follow a doctor's advice.",
               comment: "Coach settings with a medical reason chosen on this device; replaces the toggle")
    }

    /// Coupé depuis un autre appareil : ni raison, ni médecin.
    static var offNote: String {
        String(localized: "The coach is off.", comment: "Coach settings, turned off from another device; never say why")
    }

    static var offHint: String {
        String(localized: "To turn it back on, choose another answer for “Why HydroBar” in Settings › Hydration.",
               comment: "Coach settings footer when it was turned off from another device; quotes the “Why HydroBar” picker label")
    }

    static var stoppedTitle: String {
        String(localized: "Stopped Tips", comment: "Coach settings: tips refused three times in a row")
    }

    static var stoppedNote: String {
        String(localized: "After three refusals in a row, a tip stops.", comment: "Coach settings: footer under the stopped tips")
    }

    static var turnBackOn: String {
        String(localized: "Turn Back On", comment: "Coach settings: button next to a stopped tip")
    }
}
