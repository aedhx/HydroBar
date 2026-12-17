//
//  AppearanceSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Apparence : le style des cartes, choisi sur des vignettes
//  qui montrent le vrai rendu sur un mini fond d'écran (spec 2026-12-17 § 5).
//

import SwiftUI

struct AppearanceSettingsForm: View {
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize

    private var styles: [CardStyle] { CardStyle.available(supportsLiquidGlass: LiquidGlass.isSupported) }
    private var selected: CardStyle { CardStyle.selectable(stored: stored, supportsLiquidGlass: LiquidGlass.isSupported) }

    var body: some View {
        Form {
            Section {
                thumbnails
                    .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            } header: {
                Text("Card Style", comment: "Appearance settings section: how cards look")
            } footer: {
                if reduceTransparency { Text(verbatim: CardStyleText.reducedTransparencyFooter) }
            }
        }
        .navigationTitle(Text("Appearance", comment: "Settings section: look of the app"))
        .navigationBarTitleDisplayMode(.inline)
        .gatedSensoryFeedback(.selection, trigger: stored)
    }

    @ViewBuilder
    private var thumbnails: some View {
        if typeSize.isAccessibilitySize {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(styles, id: \.self) { thumbnail($0) }
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                ForEach(styles, id: \.self) { thumbnail($0) }
            }
        }
    }

    private func thumbnail(_ style: CardStyle) -> some View {
        let isSelected = style == selected
        return Button { stored = style.rawValue } label: {
            VStack(spacing: 6) {
                WallpaperView()
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.clear)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .cardSurface(.plate)
                            .padding(14)
                    }
                    .environment(\.cardStyle, style)
                    .frame(height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Brand.water, lineWidth: isSelected ? 2 : 0)
                    }
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Brand.water, .white)
                                .padding(6)
                        }
                    }
                Text(verbatim: CardStyleText.name(style))
                    .font(.footnote.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: CardStyleText.name(style)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
