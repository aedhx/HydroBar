//
//  AppearanceSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Apparence, une seule page : le thème, puis le style des cartes (gratuit, par
//  appareil, spec 2026-12-17 § 5), puis la couleur de l'anneau, le fond
//  d'écran et l'icône d'app (pack Soutien, spec § 6). Un élément verrouillé
//  s'essaie dans l'aperçu sans rien enregistrer. Sous la Feutrine, le style des
//  cartes et le fond d'écran sont cachés : ils appartiennent au Verre.
//

import SwiftUI

struct AppearanceSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @EnvironmentObject private var support: SupportStore
    @AppStorage(AppTheme.storageKey) private var storedTheme = AppTheme.glass.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isLowPower = LowPowerMode.isOn
    @State private var previewTheme: RingTheme?
    @State private var previewWallpaper: WallpaperStyle?
    @State private var previewIcon: AppIconChoice?
    @State private var currentIcon = AppIconChoice(alternateIconName: UIApplication.shared.alternateIconName)

    private var isFelt: Bool { CardStyleRoot.theme(stored: storedTheme) == .felt }

    private var hasLockedPreview: Bool {
        (previewTheme.map { !unlocked($0) } ?? false)
            || (previewWallpaper.map { !unlocked($0) } ?? false)
            || (previewIcon.map { !unlocked($0) } ?? false)
    }

    private func unlocked(_ item: some PackItem) -> Bool {
        SupportPack.canSelect(item, unlocked: support.isUnlocked)
    }

    var body: some View {
        SettingsForm {
            Section {
                ThemeChoice(style: .thumbnails, wallpaper: manager.effectiveWallpaper)
                    .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
            } header: {
                Text(verbatim: ThemeText.title)
            } footer: {
                Text(verbatim: ThemeText.footer)
            }
            if !isFelt { CardStyleSection(wallpaper: manager.effectiveWallpaper) }
            Section {
                preview
            } footer: {
                if MotionUse.explainsStillRing(lowPower: isLowPower, reduceMotion: reduceMotion) {
                    Text("Low Power Mode: the water no longer follows your movements.",
                         comment: "Appearance settings (iPhone): note under the ring preview, shown while the iPhone is in Low Power Mode")
                }
            }
            Section {
                ForEach(RingTheme.allCases, id: \.self) { theme in
                    themeRow(theme)
                }
            } header: {
                Text("Ring colour", comment: "Appearance settings: ring colour section")
            }
            if !isFelt {
                Section {
                    ForEach(WallpaperStyle.allCases, id: \.self) { style in
                        wallpaperRow(style)
                    }
                } header: {
                    Text("Wallpaper", comment: "Appearance settings: wallpaper section")
                }
            }
            Section {
                ForEach(AppIconChoice.allCases, id: \.self) { choice in
                    iconRow(choice)
                }
            } header: {
                Text("App icon", comment: "Appearance settings: app icon section")
            }
            if hasLockedPreview {
                Section {
                    NavigationLink {
                        SupportSettingsForm(manager: manager)
                    } label: {
                        Text("Unlock with the support pack", comment: "Appearance settings: opens the support page")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle(Text("Appearance", comment: "Settings section: look of the app"))
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
            .receive(on: DispatchQueue.main)) { _ in isLowPower = LowPowerMode.isOn }
        // Un fond essayé sous le Verre n'attend pas caché sous la Feutrine.
        .onChange(of: isFelt) { previewWallpaper = nil }
        .onDisappear {
            previewTheme = nil
            previewWallpaper = nil
            previewIcon = nil
        }
    }

    // MARK: - Aperçu

    private var preview: some View {
        ZStack(alignment: .topTrailing) {
            // Sous la Feutrine, la carte cousue sur son ciel, comme dans Aujourd'hui : seule, elle se
            // fondrait la nuit dans le fond des Réglages, de la même couleur.
            if isFelt {
                FeltCloth(\.sky)
                FeltFill(.card, \.card, grain: FeltFill.cardGrain, lift: .card, stitch: \.cardStitch).padding(12)
            } else {
                WallpaperView(style: previewWallpaper ?? manager.effectiveWallpaper)
            }
            ThemedWaterRing(state: WaterRingState(progress: 0.6, paceFraction: nil, tiltRadians: 0,
                                                wavePhase: 0.9, isGoalReached: false, bubbles: false),
                          percentText: "60%",
                          accessibilityLabel: String(localized: "Preview of the water ring",
                                                     comment: "VoiceOver label of the appearance preview"))
                .ringTheme(previewTheme ?? manager.effectiveRingTheme)
                .frame(width: 130, height: 130)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let icon = previewIcon {
                iconImage(icon, size: 60).padding(isFelt ? 26 : 10)
            }
        }
        .frame(height: isFelt ? 208 : 180)
        .modifier(CardStyleRoot())
        .environment(\.keepsFeltGrain, !UIAccessibility.isDarkerSystemColorsEnabled)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .listRowInsets(EdgeInsets())
    }

    // MARK: - Lignes

    private func themeRow(_ theme: RingTheme) -> some View {
        let isCurrent = manager.effectiveRingTheme == theme
        return row(name: Self.name(theme), isCurrent: isCurrent, isLocked: !unlocked(theme)) {
            HStack(spacing: 3) {
                ForEach([theme.palette.water, theme.palette.waterLight, theme.palette.goal, theme.palette.goalLight],
                        id: \.self) { hex in
                    Circle().fill(Color(ringHex: hex)).frame(width: 14, height: 14)
                }
            }
        } action: {
            if unlocked(theme) {
                manager.ringTheme = theme
                previewTheme = nil
            } else {
                previewTheme = theme
            }
        }
    }

    private func wallpaperRow(_ style: WallpaperStyle) -> some View {
        let isCurrent = manager.effectiveWallpaper == style
        return row(name: Self.name(style), isCurrent: isCurrent, isLocked: !unlocked(style)) {
            WallpaperView(style: style)
                .frame(width: 36, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        } action: {
            if unlocked(style) {
                manager.wallpaperStyle = style
                previewWallpaper = nil
            } else {
                previewWallpaper = style
            }
        }
    }

    /// L'icône en place est cochée même verrouillée : un remboursement ne la
    /// change pas (spec § 5.3).
    private func iconRow(_ choice: AppIconChoice) -> some View {
        row(name: Self.name(choice), isCurrent: currentIcon == choice, isLocked: !unlocked(choice)) {
            iconImage(choice, size: 44)
        } action: {
            if unlocked(choice) {
                previewIcon = nil
                Task { @MainActor in
                    if (try? await UIApplication.shared.setAlternateIconName(choice.alternateIconName)) != nil {
                        currentIcon = choice
                    }
                }
            } else {
                previewIcon = choice
            }
        }
    }

    private func row(name: String, isCurrent: Bool, isLocked: Bool,
                     @ViewBuilder leading: () -> some View, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                leading()
                Text(verbatim: name).foregroundStyle(.primary)
                Spacer()
                if isLocked {
                    PackLockBadge()
                }
                if isCurrent {
                    Image(systemName: "checkmark").foregroundStyle(.tint)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLocked ? "\(name), \(PackLockBadge.text)" : name)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    /// Les jeux d'icônes ne se lisent pas toujours avec `UIImage(named:)` : on
    /// passe par des jeux d'images d'aperçu, et à défaut, le nom de l'icône.
    @ViewBuilder
    private func iconImage(_ choice: AppIconChoice, size: CGFloat) -> some View {
        if let image = UIImage(named: "AppIconPreview-\(Self.assetSuffix(choice))") {
            Image(uiImage: image)
                .resizable()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .fill(Color.secondary.opacity(0.3))
                .frame(width: size, height: size)
                .overlay { Text(verbatim: Self.name(choice)).font(.caption2) }
        }
    }

    // MARK: - Noms

    private static func assetSuffix(_ choice: AppIconChoice) -> String {
        switch choice {
        case .primary: "Primary"
        case .night: "Night"
        case .lagoon: "Lagoon"
        case .amber: "Amber"
        case .coral: "Coral"
        }
    }

    private static func name(_ theme: RingTheme) -> String {
        switch theme {
        case .ocean: String(localized: "Ocean", comment: "Ring colour name")
        case .lagoon: String(localized: "Lagoon", comment: "Ring colour, wallpaper and icon name")
        case .amber: String(localized: "Amber", comment: "Ring colour and icon name")
        case .coral: String(localized: "Coral", comment: "Ring colour and icon name")
        case .violet: String(localized: "Violet", comment: "Ring colour name")
        }
    }

    private static func name(_ style: WallpaperStyle) -> String {
        switch style {
        case .origin: String(localized: "Origin", comment: "Wallpaper name (default)")
        case .night: String(localized: "Night", comment: "Wallpaper and icon name")
        case .aurora: String(localized: "Aurora", comment: "Wallpaper name")
        case .lagoon: String(localized: "Lagoon", comment: "Ring colour, wallpaper and icon name")
        }
    }

    private static func name(_ choice: AppIconChoice) -> String {
        switch choice {
        case .primary: String(localized: "Origin", comment: "Wallpaper name (default)")
        case .night: String(localized: "Night", comment: "Wallpaper and icon name")
        case .lagoon: String(localized: "Lagoon", comment: "Ring colour, wallpaper and icon name")
        case .amber: String(localized: "Amber", comment: "Ring colour and icon name")
        case .coral: String(localized: "Coral", comment: "Ring colour and icon name")
        }
    }
}

// MARK: - Style des cartes

/// Le style des cartes, choisi sur des vignettes qui montrent le vrai rendu
/// sur un mini fond d'écran (spec 2026-12-17 § 5). Gratuit, propre à l'appareil.
private struct CardStyleSection: View {
    /// Le fond d'écran effectif (pack Soutien) : les vignettes montrent celui de l'app.
    let wallpaper: WallpaperStyle
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize

    private var styles: [CardStyle] { CardStyle.available(supportsLiquidGlass: LiquidGlass.isSupported) }
    private var selected: CardStyle { CardStyle.selectable(stored: stored, supportsLiquidGlass: LiquidGlass.isSupported) }

    var body: some View {
        Section {
            thumbnails
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
        } header: {
            Text("Card Style", comment: "Appearance settings section: how cards look")
        } footer: {
            if reduceTransparency { Text(verbatim: CardStyleText.reducedTransparencyFooter) }
        }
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
                WallpaperView(style: wallpaper)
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
