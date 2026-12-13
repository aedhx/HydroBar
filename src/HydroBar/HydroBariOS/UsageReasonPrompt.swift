//
//  UsageReasonPrompt.swift
//  HydroBariOS
//
//  « Qu'est-ce qui vous amène ? » pour qui a passé l'accueil sans cette
//  question (spec onboarding-pourquoi § 5). Même place et même contenant que
//  PresetSuggestionBanner, avec les polices du site pour le Dynamic Type.
//  Un tap enregistre la raison et ne touche à aucun réglage, même pour
//  « juste voir » : elle ne sert qu'au rappel. « Plus tard » l'écarte pour
//  de bon ; la raison reste modifiable dans Réglages.
//

import SwiftUI

struct UsageReasonPrompt: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(verbatim: UsageReasonText.question)
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.water)
            }
            .accessibilityAddTraits(.isHeader)

            ForEach(UsageReason.allCases, id: \.self) { reason in
                Button {
                    manager.setUsageReason(reason)
                } label: {
                    Text(verbatim: reason.label)
                        .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                        .multilineTextAlignment(.leading)
                        // Avec la marge du style bordé, la touche dépasse 44 pt.
                        .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                }
                .buttonStyle(.bordered)
            }

            Button {
                manager.markUsageReasonAsked()
            } label: {
                Text(verbatim: UsageReasonText.later)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Brand.waterLight)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
            .fill(Theme.presetFill))
        .accessibilityElement(children: .contain)
    }
}
