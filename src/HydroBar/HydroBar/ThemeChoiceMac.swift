//
//  ThemeChoiceMac.swift
//  HydroBar
//
//  Le choix du thème sur le Mac (spec 2026-12-24 § 6) : deux vignettes du
//  popover, au vrai rendu. Offert à tous, propre à l'appareil.
//

import SwiftUI

struct ThemeChoiceMac: View {
    @AppStorage(AppTheme.storageKey) private var stored = AppTheme.glass.rawValue

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(AppTheme.allCases, id: \.self) { theme in
                let isChosen = CardStyleRoot.theme(stored: stored) == theme
                Button { stored = theme.rawValue } label: { thumbnail(theme, isChosen: isChosen) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: ThemeText.name(theme)))
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: ThemeText.title))
    }

    private func thumbnail(_ theme: AppTheme, isChosen: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return VStack(spacing: 5) {
            PopoverMiniature(theme: theme)
                .frame(width: 92, height: 104)
                .clipShape(shape)
                .overlay { shape.strokeBorder(Color.primary.opacity(0.15), lineWidth: 1) }
                .padding(3)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.tint, lineWidth: isChosen ? 3 : 0)
                }
            Text(verbatim: ThemeText.name(theme))
                .fontWeight(isChosen ? .semibold : .regular)
        }
        .contentShape(Rectangle())
    }
}

/// Aujourd'hui en petit : le fond, l'anneau, trois touches et le bouton, dessinés par les vues du popover.
private struct PopoverMiniature: View {
    let theme: AppTheme

    /// Dessinée deux fois plus grande, puis réduite d'un bloc : le grain et les bords gardent leurs proportions.
    private static let scale: CGFloat = 0.5

    var body: some View {
        GeometryReader { proxy in
            Scene()
                .frame(width: proxy.size.width / Self.scale, height: proxy.size.height / Self.scale)
                .scaleEffect(Self.scale)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .modifier(CardStyleRoot(forced: theme))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct Scene: View {
        @Environment(\.isFelt) private var isFelt
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            VStack(spacing: 14) {
                ring.frame(width: 92, height: 92)
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in piece(\.key, glass: Theme.presetFill).frame(height: 22) }
                }
                piece(\.action, glass: Theme.water).frame(height: 24)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(PopoverCard())
            .background { if isFelt { FeltCloth(\.sky) } else { Color(nsColor: .windowBackgroundColor) } }
        }

        @ViewBuilder private var ring: some View {
            if isFelt {
                let size = FeltRingSize(diameter: 92, thickness: 11), palette = FeltPalette.of(scheme)
                ZStack {
                    FeltRail(size: size)
                    FeltTube(progress: 0.6, tones: palette.ringTones(for: .ocean, isGoalReached: false), size: size)
                }
            } else {
                RingArcs(progress: 0.6, isGoalReached: false, lineWidth: 11).padding(5.5)
            }
        }

        @ViewBuilder private func piece(_ role: KeyPath<FeltPalette, FeltTone>, glass: Color) -> some View {
            if isFelt { FeltFill(.rounded(7), role, lift: .badge) } else { RoundedRectangle(cornerRadius: 7).fill(glass) }
        }
    }
}
