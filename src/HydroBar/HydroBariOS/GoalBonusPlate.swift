//
//  GoalBonusPlate.swift
//  HydroBariOS
//
//  La plaque calme de proposition (spec Santé § 4.2), au style des plaques
//  du site (PlateView) : icône, titre, phrase, ✕ et « Ajouter ». La plaque Chaleur
//  porte la marque Météo d'Apple et son lien légal, comme Apple l'exige.
//

import SwiftUI
import WeatherKit

struct GoalBonusPlate: View {
    let item: GoalBonus.Item
    let format: (Double) -> String
    let onAdd: () -> Void
    let onDismiss: () -> Void
    @Environment(\.isFelt) private var isFelt

    private var isHeat: Bool {
        if case .heat = item.source { return true }
        return false
    }

    var body: some View {
        PlateView(symbol: isHeat ? "thermometer.sun.fill" : "figure.run",
                  symbolColor: isHeat ? Brand.warning : Brand.waterLight,
                  title: GoalBonus.title(for: item),
                  message: GoalBonus.question(for: item, format: format),
                  actionTitle: GoalBonus.actionTitle(for: item, format: format),
                  onAction: onAdd, onDismiss: onDismiss) {
            // La marque Météo d'Apple accompagne toujours la chaleur.
            if isHeat {
                if isFelt { WeatherAttributionView().tint(Brand.waterLight) } else { WeatherAttributionView() }
            }
        }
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
