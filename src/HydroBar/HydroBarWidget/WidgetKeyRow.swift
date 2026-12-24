//
//  WidgetKeyRow.swift
//  HydroBarWidget
//
//  La rangée de touches des widgets, iPhone et Mac : des touches de même
//  largeur, et un même libellé pour toutes, le plus long qui tient dans la
//  plus étroite. L'intention reste `AddWaterIntent`.
//

import AppIntents
import SwiftUI
import WidgetKit

/// Des colonnes de même largeur. La largeur idéale est celle de la plus grande
/// multipliée par leur nombre : `ViewThatFits` rejette alors une rangée dont
/// une seule touche déborderait (une `HStack` n'annonce que la somme).
struct EqualColumns: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal = subviews.map { $0.sizeThatFits(.unspecified) }
        let count = CGFloat(subviews.count)
        let width = proposal.width ?? ((ideal.map(\.width).max() ?? 0) * count + spacing * max(count - 1, 0))
        return CGSize(width: width, height: ideal.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let count = CGFloat(subviews.count)
        let width = (bounds.width - spacing * (count - 1)) / count
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + (width + spacing) * CGFloat(index), y: bounds.minY),
                          proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}

struct WidgetKeyRow: View {
    let keys: [SnapshotPreset]
    let unit: AppUnit
    let steps: [WidgetKeyFit.Step]

    var body: some View {
        // Les essais sont écrits en dur : `ViewThatFits` plante sur un `ForEach`.
        ViewThatFits(in: .horizontal) {
            row(steps[0])
            row(steps[1])
            row(steps[2])
            row(steps[3])
            row(steps[4])
            row(steps[5])
        }
    }

    private func row(_ step: WidgetKeyFit.Step) -> some View {
        EqualColumns(spacing: WidgetKeyFit.keySpacing) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, preset in
                WidgetPresetKey(preset: preset, unit: unit, step: step)
            }
        }
    }
}

private struct WidgetPresetKey: View {
    let preset: SnapshotPreset
    let unit: AppUnit
    let step: WidgetKeyFit.Step
    #if os(macOS)
    @Environment(\.colorScheme) private var colorScheme
    #endif

    /// VoiceOver garde la boisson et l'unité, même quand le libellé les perd.
    private var spokenLabel: String {
        let amount = WidgetKeyFit.label(ml: preset.ml, unit: unit, form: .signed)
        return preset.isWater || preset.name.isEmpty ? amount : "\(preset.name), \(amount)"
    }

    var body: some View {
        Button(intent: AddWaterIntent(preset: preset)) {
            surface(
                HStack(spacing: WidgetKeyFit.iconSpacing) {
                    if !preset.isWater {
                        Image(systemName: preset.symbol).foregroundStyle(iconTint)
                    }
                    Text(verbatim: WidgetKeyFit.label(ml: preset.ml, unit: unit, form: step.form))
                }
                .lineLimit(1)
                // Un volume hors norme se réduit encore : jamais de « … ».
                .minimumScaleFactor(0.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: spokenLabel))
    }

    #if os(iOS)
    private var iconTint: Color { widgetTint(WidgetKeyFit.legibleTint(preset.tintHex)) }

    private func surface(_ label: some View) -> some View {
        label
            .font(BrandFonts.text(WidgetKeyFit.fontSize * step.scale, weight: .semibold, relativeTo: .caption))
            .monospacedDigit()
            .foregroundStyle(Brand.labelOnDark)
            .padding(.horizontal, step.padding)
            .frame(maxWidth: .infinity, minHeight: WidgetKeyFit.keyHeight, maxHeight: .infinity)
            .background(Brand.waterTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .widgetAccentable()
    }
    #else
    private var iconTint: Color {
        let backdrop = colorScheme == .dark ? WidgetKeyFit.macDarkBackdrop : WidgetKeyFit.macLightBackdrop
        return widgetTint(WidgetKeyFit.legibleTint(preset.tintHex, on: backdrop))
    }

    /// Style du Mac ; 11 pt au moins, d'où un point de départ plus haut.
    private func surface(_ label: some View) -> some View {
        label
            .font(.system(size: max(12 * step.scale, 11), weight: .medium))
            .padding(.horizontal, 2)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.fill.secondary, in: RoundedRectangle(cornerRadius: 7))
    }
    #endif
}
