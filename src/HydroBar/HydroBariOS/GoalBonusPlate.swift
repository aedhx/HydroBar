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
            // La marque Météo a sa propre ligne : elle ne se serre pas avec
            // les boutons, en français ni aux grandes tailles de texte.
            if isHeat { WeatherAttributionView() }
            HStack(spacing: 10) {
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

/// Marque « Météo » combinée et lien vers les sources des données. Tant
/// que la marque n'est pas chargée (hors ligne, ou build sans WeatherKit),
/// un lien texte « Météo Apple » vers la même page légale la remplace :
/// une donnée météo n'est jamais montrée sans attribution.
struct WeatherAttributionView: View {
    static let legalPage = URL(string: "https://weatherkit.apple.com/legal-attribution.html")!

    /// Le lien de repli s'affiche aussi sans WeatherKit (plaque de capture) ;
    /// les réglages le coupent dans un build sans météo.
    var showsFallback = true
    @State private var attribution: WeatherAttribution?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 8) {
            if attribution == nil && showsFallback {
                Link(destination: Self.legalPage) {
                    Text("Apple Weather", comment: "Link to Apple's weather data attribution page, shown when the Weather mark isn't loaded")
                }
                .font(.caption)
            }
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
