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
                placeholder: placeholderMl.map { NumberInput.fieldText(unit.fromMl($0), fractionDigits: unit.inputFractionDigits) },
                onClear: onClear,
                onCommit: { onCommit(manager.mlValue(from: $0)) }
            )
        } label: {
            title
        }
    }
}

/// Bouton « OK » au-dessus du pavé numérique, qui n'a pas de touche Entrée :
/// la perte du focus valide la saisie.
struct KeyboardDoneToolbar: ViewModifier {
    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done", comment: "Onboarding navigation")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }
}
