//
//  GoalBonusPlate.swift
//  HydroBariOS
//
//  La plaque calme de proposition (spec Santé § 4.2), au style des plaques
//  du site : icône, texte, « Non merci » et « Ajouter ». La plaque Chaleur
//  porte la marque Météo d'Apple et son lien légal, comme Apple l'exige.
//

import SwiftUI
import WeatherKit

struct GoalBonusPlate: View {
    let item: GoalBonus.Item
    let format: (Double) -> String
    let onAdd: () -> Void
    let onDismiss: () -> Void

    private var isHeat: Bool {
        if case .heat = item.source { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isHeat ? "thermometer.sun.fill" : "figure.run")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Brand.waterLight)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Brand.pillFill))
                    .accessibilityHidden(true)
                Text(verbatim: GoalBonus.prompt(for: item, format: format))
                    .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 10) {
                if isHeat { WeatherAttributionView() }
                Spacer(minLength: 0)
                Button(String(localized: "No Thanks", comment: "Preset suggestion: dismiss"), action: onDismiss)
                    .buttonStyle(PlatePill(prominent: false))
                Button(String(localized: "Add", comment: "Past drink form: confirm"), action: onAdd)
                    .buttonStyle(PlatePill(prominent: true))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPane(.plate, cornerRadius: 18)
    }
}

private struct PlatePill: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BrandFonts.text(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(prominent ? Brand.labelOnDark : Brand.labelOnDark2)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(prominent ? Brand.action : Brand.pillFill))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Marque « Météo » combinée et lien vers les sources des données. Rien
/// dans un build sans WeatherKit (l'appel n'est pas tenté).
struct WeatherAttributionView: View {
    @State private var attribution: WeatherAttribution?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 8) {
            if let attribution {
                AsyncImage(url: colorScheme == .dark ? attribution.combinedMarkDarkURL : attribution.combinedMarkLightURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Text(verbatim: attribution.serviceName)
                }
                .frame(height: 12)
                .accessibilityLabel(Text(verbatim: attribution.serviceName))
                Link(destination: attribution.legalPageURL) {
                    Text("Weather data sources", comment: "Link to the legal attribution of weather data")
                }
                .font(.caption)
            }
        }
        .task {
            guard HeatService.isAvailable, attribution == nil else { return }
            attribution = try? await WeatherService.shared.attribution
        }
    }
}
