//
//  DayStamped.swift
//  HydroBar
//
//  Une valeur gardée en mémoire avec le jour où elle a été lue. Passé
//  minuit elle ne vaut plus rien : les séances et la température d'hier ne
//  doivent jamais devenir la proposition d'aujourd'hui.
//

import Foundation

struct DayStamped<Value> {
    let value: Value
    let day: Date

    init(_ value: Value, at date: Date, calendar: Calendar) {
        self.value = value
        self.day = calendar.startOfDay(for: date)
    }

    /// La valeur si elle date du jour de `now`, sinon `nil`.
    func value(on now: Date, calendar: Calendar) -> Value? {
        calendar.startOfDay(for: now) == day ? value : nil
    }
}
