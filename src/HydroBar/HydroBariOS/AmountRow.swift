//
//  AmountRow.swift
//  HydroBariOS
//
//  Ligne de réglage avec une quantité dans l'unité choisie, validée et
//  bornée par ValidatedNumberField. Le pendant iPhone d'AmountField (Mac).
//

import SwiftUI

struct AmountRow: View {
    @ObservedObject var manager: HydrationManager
    let title: Text
    let valueMl: Double?
    let rangeMl: ClosedRange<Double>
    var placeholderMl: Double?
    var onClear: (() -> Void)?
    let onCommit: (Double) -> Void

    @Environment(\.isFelt) private var isFelt

    var body: some View {
        let unit = manager.selectedUnit
        LabeledContent {
            ValidatedNumberField(
                value: valueMl.map(unit.fromMl),
                range: unit.fromMl(rangeMl.lowerBound)...unit.fromMl(rangeMl.upperBound),
                format: { NumberInput.fieldText($0, fractionDigits: unit.inputFractionDigits) },
                alignment: .trailing,
                fieldWidth: 90,
                suffix: unit.symbol,
                unit: unit,
                isBordered: !isFelt,
                placeholder: placeholderMl.map { NumberInput.fieldText(unit.fromMl($0), fractionDigits: unit.inputFractionDigits) },
                onClear: onClear,
                onCommit: { onCommit(manager.mlValue(from: $0)) }
            )
        } label: {
            title.feltText(\.ink)
        }
    }
}
