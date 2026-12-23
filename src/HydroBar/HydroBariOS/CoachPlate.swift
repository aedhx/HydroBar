//
//  CoachPlate.swift
//  HydroBariOS
//
//  La plaque du coach (spec Coach § A2), au format commun des plaques : un
//  conseil et son geste (« Boire 25 cl », « Compris »), ou « En faire une
//  habitude ? » après un creux accepté. ✕ et le balayage refusent.
//

import SwiftUI

struct CoachPlate: View {
    let content: CoachPlateState.Content
    let format: (Double) -> String
    let onAccept: (CoachAdvice) -> Void
    let onDismiss: (CoachAdvice) -> Void
    let onChooseMoment: () -> Void
    let onDeclineMoment: () -> Void

    var body: some View {
        switch content {
        case .advice(let advice):
            PlateView(symbol: Self.symbol(advice.kind), symbolColor: Brand.waterLight,
                      title: CoachText.title(advice), message: CoachText.message(advice),
                      actionTitle: CoachText.action(advice, format: format),
                      onAction: { onAccept(advice) }, onDismiss: { onDismiss(advice) })
                // Une plaque par conseil : celle qu'on balaie n'emporte pas la suivante.
                .id(advice.kind)
        case .cueOffer:
            PlateView(symbol: "repeat", symbolColor: Brand.waterLight,
                      title: CoachText.cueOfferTitle, message: CoachText.cueOfferMessage,
                      actionTitle: CoachText.chooseMoment,
                      onAction: onChooseMoment, onDismiss: onDeclineMoment)
                .id("cue")
        }
    }

    private static func symbol(_ kind: CoachAdviceKind) -> String {
        switch kind {
        case .dip: "drop.fill"
        case .coffee: "cup.and.saucer.fill"
        case .weakDay: "sunrise.fill"
        }
    }
}
