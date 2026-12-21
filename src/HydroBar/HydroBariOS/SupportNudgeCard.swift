//
//  SupportNudgeCard.swift
//  HydroBariOS
//
//  La mention unique du pack Soutien sur Aujourd'hui, après 7 jours réguliers
//  (spec pack-soutien § 6). Même contenant que UsageReasonPrompt ; un tap, sur
//  l'un ou l'autre bouton, l'écarte pour de bon.
//

import SwiftUI

struct SupportNudgeCard: View {
    let onDiscover: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("You've been drinking regularly for 7 days. HydroBar is free: if it helps you, you can support it.",
                     comment: "Today card shown once after 7 regular days, inviting to support the app")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "heart")
                    .foregroundStyle(Theme.water)
            }

            HStack(spacing: 8) {
                Button(action: onDiscover) {
                    Text("Discover", comment: "Support card button: opens the support page in Settings")
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                            .fill(Brand.inset))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                            .strokeBorder(Brand.keyRim, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())

                Button(action: onDismiss) {
                    Text("No thanks", comment: "Support card button: dismisses the card for good")
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.waterLight)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
            .fill(Theme.presetFill))
        .accessibilityElement(children: .contain)
    }
}
