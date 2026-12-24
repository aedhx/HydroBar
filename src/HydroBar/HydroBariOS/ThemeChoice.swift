//
//  ThemeChoice.swift
//  HydroBariOS
//
//  Le choix du thème (spec 2026-12-24 § 1 et 6) : deux vignettes au vrai rendu
//  dans Réglages › Apparence, deux touches dans l'accueil, où l'écran entier
//  change au toucher. Offert à tous, propre à l'appareil.
//

import SwiftUI

/// Les deux thèmes côte à côte ; aux plus grandes tailles, l'un sous l'autre.
struct ThemeChoice: View {
    enum Style { case thumbnails, keys }

    let style: Style
    /// Le fond d'écran du Verre, tel que l'app le montre.
    let wallpaper: WallpaperStyle
    @AppStorage(AppTheme.storageKey) private var stored = AppTheme.glass.rawValue
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let pair = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: style == .keys ? 10 : 12))
        pair {
            ForEach(AppTheme.allCases, id: \.self) { theme in
                let isChosen = CardStyleRoot.theme(stored: stored) == theme
                Button { stored = theme.rawValue } label: {
                    switch style {
                    case .thumbnails: thumbnail(theme, isChosen: isChosen)
                    case .keys: key(theme, isChosen: isChosen)
                    }
                }
                .modifier(ChoiceButton(isInList: style == .thumbnails))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: ThemeText.name(theme)))
                .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
            }
        }
        .gatedSensoryFeedback(.selection, trigger: stored)
    }

    private func thumbnail(_ theme: AppTheme, isChosen: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(spacing: 6) {
            ThemeMiniature(theme: theme, wallpaper: wallpaper)
                .frame(height: 150)
                .clipShape(shape)
                .overlay { shape.strokeBorder(.tint, lineWidth: isChosen ? 2.5 : 0) }
                .overlay(alignment: .topTrailing) {
                    if isChosen {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.white, .tint)
                            .padding(6)
                    }
                }
            Text(verbatim: ThemeText.name(theme))
                .font(.footnote.weight(isChosen ? .semibold : .regular))
                .foregroundStyle(.primary)
        }
        .contentShape(Rectangle())
    }

    private func key(_ theme: AppTheme, isChosen: Bool) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: ThemeText.name(theme))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            ChoiceMark(isChosen: isChosen, size: 18)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 44)
        .choicePiece(radius: 14, isChosen: isChosen)
        .contentShape(Rectangle())
    }
}

/// Dans une ligne de liste, un style neutre : sinon toute la ligne répond.
private struct ChoiceButton: ViewModifier {
    let isInList: Bool

    func body(content: Content) -> some View {
        if isInList { content.buttonStyle(.plain) } else { content.buttonStyle(PressableStyle()) }
    }
}

/// Aujourd'hui en petit : le fond, la carte, l'anneau et trois touches, dessinés par les vues de l'app.
private struct ThemeMiniature: View {
    let theme: AppTheme
    let wallpaper: WallpaperStyle
    @Environment(\.colorScheme) private var scheme

    /// Dessinée deux fois plus grande, puis réduite d'un bloc : le grain et les bords gardent leurs proportions.
    private static let scale: CGFloat = 0.5

    var body: some View {
        GeometryReader { proxy in
            scene
                .frame(width: proxy.size.width / Self.scale, height: proxy.size.height / Self.scale)
                .scaleEffect(Self.scale)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        // Le Verre est toujours sombre ; la Feutrine suit le système.
        .environment(\.colorScheme, theme == .felt ? scheme : .dark)
        .modifier(CardStyleRoot(forced: theme))
        .environment(\.keepsFeltGrain, !UIAccessibility.isDarkerSystemColorsEnabled)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var scene: some View {
        VStack(spacing: 18) {
            ThemedWaterRing(state: WaterRingState(progress: 0.59, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                                  isGoalReached: false, bubbles: false),
                            percentText: "", accessibilityLabel: "")
                .frame(width: 140, height: 140)
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { _ in
                    let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                    PieceFill(shape, Brand.waterTintStrong, felt: FeltFill(.key, \.key))
                        .overlay { GlassRim(shape, Brand.keyRim) }
                }
            }
            .frame(height: 40)
        }
        .padding(24)
        .frame(maxWidth: 270)
        .cardSurface(.card, isSewn: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ThemedWallpaper(style: wallpaper, hasSea: true) }
    }
}
