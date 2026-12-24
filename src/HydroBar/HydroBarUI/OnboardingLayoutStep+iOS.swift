//
//  OnboardingLayoutStep+iOS.swift
//  HydroBar
//
//  L'étape « Votre écran Aujourd'hui » de l'accueil iPhone (spec Cartes en
//  feutrine § 2.2) : Essentiel ou Complet, avec une miniature, puis quatre
//  interrupteurs qui la changent en direct. Au-dessus, le thème (spec 2026-12-24
//  § 6), qui s'applique au toucher. De la disposition, rien n'est écrit ici : la
//  disposition choisie s'enregistre à « Terminé » (`OnboardingView`).
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    var iosLayoutStep: some View {
        stepLayout(title: TodayLayoutText.title, subtitle: TodayLayoutText.subtitle, isDense: true) {
            LayoutChooser(layout: $layout, basePreset: $basePreset,
                          showsStreak: manager.showStreak && reason?.hidesStreak != true, wallpaper: manager.effectiveWallpaper,
                          miniatureHeight: stepViewportHeight < 650 ? 96 : 140)
        }
    }
}

private struct LayoutChooser: View {
    @Binding var layout: TodayLayout
    @Binding var basePreset: TodayPreset
    /// Faux quand la série est masquée, ou le sera par la raison choisie :
    /// ni interrupteur, ni pastille dans les miniatures.
    let showsStreak: Bool
    let wallpaper: WallpaperStyle
    /// Plus basse quand l'écran l'est : la page tient sur un iPhone 17 ; sur un petit iPhone, les deux
    /// choix sont entiers et le premier interrupteur dépasse, qui dit que la page défile.
    let miniatureHeight: CGFloat
    /// Compte les choix d'Essentiel ou de Complet : un retour haptique chacun.
    /// Les interrupteurs ont déjà celui du système.
    @State private var choiceCount = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Aux tailles d'accessibilité, les deux choix passent l'un sous l'autre.
        let pair = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        let switches = TodayLayout.onboardingSwitches(showsStreak: showsStreak)
        VStack(alignment: .leading, spacing: 12) {
            // Le thème d'abord : l'écran entier le montre au toucher.
            ThemeChoice(style: .keys, wallpaper: wallpaper)
                // Rien à l'écran ne dit de quoi « Verre » et « Feutrine » sont le choix : VoiceOver le dit.
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text(verbatim: ThemeText.title))
            pair {
                ForEach(TodayPreset.allCases, id: \.self) { choice($0) }
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(switches, id: \.self) { block in
                    if block != switches.first { Rectangle().fill(Brand.hairline).frame(height: 1) }
                    Toggle(isOn: Binding(get: { layout.isVisible(block) },
                                         set: { layout = layout.switching(block, visible: $0, showsStreak: showsStreak) })) {
                        Text(verbatim: TodayEditPanel.name(block))
                    }
                    .tint(Brand.action)
                    .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
                    .frame(minHeight: 44)
                }
            }
            .padding(.horizontal, 14)
            .panelPiece()
        }
        .gatedSensoryFeedback(.selection, trigger: choiceCount)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.35), value: layout)
        // La raison de l'étape 1 a pu retirer l'interrupteur Série depuis.
        .onChange(of: showsStreak, initial: true) {
            layout = layout.shownInOnboarding(stored: UserDefaults.standard.string(forKey: TodayLayout.key),
                                              showsStreak: showsStreak)
        }
        .onChange(of: layout) { if let preset = layout.preset { basePreset = preset } }
    }

    /// Le choix en vigueur montre la disposition telle qu'elle est ; l'autre,
    /// ce qu'il donnerait. Une combinaison libre ne coche aucun des deux :
    /// elle se voit dans la miniature du dernier choisi, dont elle part.
    private func choice(_ preset: TodayPreset) -> some View {
        let isSelected = layout.preset == preset
        let shown = preset == basePreset && layout.preset == nil ? layout : preset.layout
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button {
            guard !isSelected else { return }
            layout = preset.layout
            choiceCount += 1
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                TodayMiniature(layout: shown, showsStreak: showsStreak, height: miniatureHeight)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(verbatim: TodayLayoutText.name(preset))
                            .font(BrandFonts.display(18, weight: .bold, relativeTo: .headline))
                            .foregroundStyle(Brand.labelOnDark)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        ChoiceMark(isChosen: isSelected, size: 18)
                    }
                    Text(verbatim: TodayLayoutText.summary(preset, showsStreak: showsStreak))
                        .font(BrandFonts.text(14, relativeTo: .footnote))
                        .foregroundStyle(Brand.labelOnDark2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .choicePiece(radius: 18, isChosen: isSelected)
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: TodayLayoutText.name(preset)))
        .accessibilityValue(Text(verbatim: TodayLayoutText.summary(preset, showsStreak: showsStreak)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Aujourd'hui en miniature : l'anneau, une barre par bloc visible, les
/// touches et le maintien. L'anneau grandit quand il reste de la place.
/// Dessinée aux proportions d'un iPhone à la taille où tout tient, puis réduite
/// d'un bloc. Décoratif : le choix lit son contenu à VoiceOver.
private struct TodayMiniature: View {
    let layout: TodayLayout
    let showsStreak: Bool
    let height: CGFloat

    private static let size = CGSize(width: 104, height: 210)
    private var scale: CGFloat { height / Self.size.height }

    /// Hauteur et largeur (en part) de chaque bloc ; la ligne du journal reste
    /// toujours, l'aperçu la rend plus haute.
    private var bars: [(id: String, width: CGFloat, height: CGFloat)] {
        layout.order.compactMap { block in
            switch block {
            case .drinks: layout.isVisible(.drinks) ? (block.rawValue, 0.5, 9) : nil
            case .streak: showsStreak && layout.isVisible(.streak) ? (block.rawValue, 0.55, 13) : nil
            case .challenge: layout.isVisible(.challenge) ? (block.rawValue, 0.8, 14) : nil
            case .bonus: layout.isVisible(.bonus) ? (block.rawValue, 1, 18) : nil
            case .log: (block.rawValue, layout.isVisible(.log) ? 1 : 0.4, layout.isVisible(.log) ? 18 : 7)
            case .holdButton: nil
            }
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            ThemedWaterRing(state: WaterRingState(progress: 0.59, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                                  isGoalReached: false, bubbles: false),
                            percentText: "", accessibilityLabel: "")
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity, minHeight: 40, maxHeight: .infinity)
            ForEach(bars, id: \.id) { bar in
                GeometryReader { proxy in
                    Capsule().fill(Brand.labelOnDark.opacity(0.12))
                        .frame(width: proxy.size.width * bar.width)
                        .frame(maxWidth: .infinity)
                }
                .frame(height: bar.height)
                .transition(.opacity)
            }
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Brand.waterTintStrong)
                }
            }
            .frame(height: 20)
            if layout.isVisible(.holdButton) {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Brand.action).frame(height: 18)
            }
        }
        .padding(10)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Brand.miniature))
        .scaleEffect(scale)
        .frame(width: Self.size.width * scale, height: height)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}
#endif
