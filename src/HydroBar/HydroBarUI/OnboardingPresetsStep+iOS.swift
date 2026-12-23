//
//  OnboardingPresetsStep+iOS.swift
//  HydroBar
//
//  L'étape « Vos verres habituels » de l'accueil iPhone : les trois touches
//  modifiables, et ce que l'une d'elles remplit de l'objectif.
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    var iosPresetsStep: some View {
        stepLayout(title: String(localized: "Your usual glasses", comment: "Onboarding step title"),
                   subtitle: presetsSubtitle) {
            // Le plateau des presets du site : une plaque qui porte les touches.
            HStack(alignment: .top, spacing: 10) {
                ForEach(Array(manager.presetVolumesMl.enumerated()), id: \.offset) { index, preset in
                    VStack(spacing: 10) {
                        presetKey(index: index, preset: preset)
                            // Toucher une touche (ou son champ) choisit le
                            // preset de l'aperçu.
                            .simultaneousGesture(TapGesture().onEnded { selectPreview(index) })
                        Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"), index + 1))
                            .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                            .foregroundStyle(Brand.labelOnDark2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))

            presetPreview

            // Les touches sont trop étroites pour les bornes : elles
            // s'affichent une fois, en dessous.
            if !rejectedPresets.isEmpty {
                Text(ValidatedNumberField.boundsHint(range: displayRange(HydrationLimits.single), format: formatForInput))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Theme.warning)
            }
        }
    }

    /// Une touche du site (`waterTint`, filet blanc à 14 %) qui porte le
    /// champ du preset.
    private func presetKey(index: Int, preset: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(spacing: 2) {
            ValidatedNumberField(
                value: manager.selectedUnit.fromMl(preset),
                range: displayRange(HydrationLimits.single),
                format: formatForInput,
                alignment: .center,
                unit: manager.selectedUnit,
                isBordered: false,
                rejection: Binding(
                    get: { rejectedPresets.contains(index) },
                    set: { rejected in
                        if rejected { rejectedPresets.insert(index) } else { rejectedPresets.remove(index) }
                    }),
                onCommit: {
                    updatePreset(index, $0)
                    selectPreview(index)
                }
            )
            .font(BrandFonts.display(30, weight: .bold, relativeTo: .title))
            .monospacedDigit()
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(shape.fill(Brand.waterTint))
        .overlay {
            // Le preset de l'aperçu porte un liseré d'eau claire.
            if index == shownPreviewPreset {
                shape.strokeBorder(Brand.waterLight.opacity(0.85), lineWidth: 2)
            } else {
                shape.strokeBorder(Brand.keyRim, lineWidth: 1)
            }
        }
        .contentShape(shape)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.25), value: shownPreviewPreset)
    }

    /// L'index de l'aperçu, ramené dans les bornes si la liste raccourcit.
    private var shownPreviewPreset: Int {
        min(max(previewPreset, 0), max(manager.presetVolumesMl.count - 1, 0))
    }

    private func selectPreview(_ index: Int) {
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.6)) { previewPreset = index }
    }

    /// Ce qu'un verre représente dans la journée : l'anneau d'eau rempli de
    /// preset / objectif, et « 25 cl / 200 cl » dessous. Décoratif.
    private var presetPreview: some View {
        let presets = manager.presetVolumesMl
        let goal = manager.defaultTargetMl
        let amount = presets.indices.contains(shownPreviewPreset) ? presets[shownPreviewPreset] : 0
        let progress = goal > 0 ? min(amount / goal, 1) : 0
        return VStack(spacing: 12) {
            WaterRingView(state: WaterRingState(progress: progress,
                                                paceFraction: nil,
                                                tiltRadians: 0,
                                                wavePhase: 0.9,
                                                isGoalReached: false,
                                                bubbles: false),
                          // Même mise en forme que l'anneau d'Aujourd'hui.
                          percentText: "\(ProgressPercent.whole(progress))%",
                          accessibilityLabel: "")
                .aspectRatio(1, contentMode: .fit)
                .containerRelativeFrame(.horizontal) { width, _ in width * 0.52 }
                .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: progress)
            Text("\(manager.displayValue(for: amount)) / \(manager.displayValue(for: goal))")
                .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .monospacedDigit()
                .contentTransition(.numericText(value: amount))
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}
#endif
