//
//  NotificationPlate.swift
//  HydroBariOS
//
//  La plaque de notification du site (§ 4.3) : vitre `plate`, rayon 18,
//  icône de l'app, titre, message et un bouton d'action en pastille.
//

import SwiftUI

struct NotificationPlate: View {
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 18

    init(title: String, message: String, actionTitle: String, action: @escaping () -> Void) {
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(spacing: 12) {
            // `Image("AppIcon")` n'est pas accessible : une goutte blanche
            // dans un carré arrondi `action` en tient lieu.
            Image(systemName: "drop.fill")
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Brand.action))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: title)
                    .font(BrandFonts.text(15, weight: .bold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                Text(verbatim: message)
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: action) {
                Text(verbatim: actionTitle)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.12)))
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(12)
        .glassPane(.plate, cornerRadius: 18)
        .shadow(color: .black.opacity(0.26), radius: 20, y: 18)
    }
}
