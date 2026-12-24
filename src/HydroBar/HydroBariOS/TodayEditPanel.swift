//
//  TodayEditPanel.swift
//  HydroBariOS
//
//  Le mode Modifier de l'écran Aujourd'hui (spec Personnalisation § 4.2) :
//  à la place des blocs, la liste des blocs (montrer, masquer, monter,
//  descendre), la boisson de « Maintenir pour ajouter », et les deux
//  dispositions toutes faites, Essentiel et Complet (spec Cartes en feutrine
//  § 2.4). Réglages locaux à l'iPhone, jamais synchronisés. On réordonne par
//  flèches, accessibles à VoiceOver sans geste particulier.
//

import SwiftUI

struct TodayEditPanel: View {
    @ObservedObject var manager: HydrationManager
    @AppStorage(TodayLayout.key) private var layoutRaw = ""
    @AppStorage(TodayLayout.holdDrinkKey) private var holdDrinkRaw = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Compte les gestes qui changent la disposition (flèches, Essentiel,
    /// Complet) : un seul retour haptique chacun.
    @State private var changeCount = 0

    /// Sans touche « + » (six touches), le conseil ne la mentionne pas.
    @ViewBuilder private var keysHint: some View {
        if manager.canAddQuickPreset {
            Text("Touch a key below to change it, or + to add one.",
                 comment: "Edit mode of Today: how to edit the quick keys")
        } else {
            Text("Touch a key below to change it.",
                 comment: "Edit mode of Today: how to edit the quick keys when all six keys are used")
        }
    }

    var body: some View {
        let layout = TodayLayout.decode(layoutRaw)
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                heading(Text("Blocks on Today", comment: "Edit mode of Today: title of the list of blocks"))
                ForEach(layout.order, id: \.self) { block in
                    row(block, layout: layout)
                    hairline
                }
                row(.holdButton, layout: layout)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("The log row always stays, to open the full log.",
                     comment: "Edit mode of Today: what hiding the log preview keeps")
                // Sans cette note, l'interrupteur paraîtrait sans effet un jour d'eau seule.
                Text("Today's drinks only show on days with a drink other than water.",
                     comment: "Edit mode of Today: when the drinks row under the ring appears")
            }
            .font(BrandFonts.text(13, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .fixedSize(horizontal: false, vertical: true)
            holdDrinkPicker
                .gatedSensoryFeedback(.selection, trigger: holdDrinkRaw)
            keysHint
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
            presetButtons(layout)
        }
        .padding(16)
        .panelPiece()
        .gatedSensoryFeedback(.selection, trigger: changeCount)
    }

    // MARK: - Essentiel et Complet

    /// Celle en vigueur est cochée ; une combinaison libre ne coche rien.
    private func presetButtons(_ layout: TodayLayout) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            heading(Text("Layout", comment: "Edit mode of Today: title above the Essential and Complete buttons"))
            // Aux tailles d'accessibilité, toujours empilés, comme les blocs.
            if dynamicTypeSize.isAccessibilitySize {
                stackedPresets(layout)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        ForEach(TodayPreset.allCases, id: \.self) { presetButton($0, layout: layout, shrinks: false) }
                    }
                    stackedPresets(layout)
                }
            }
        }
    }

    private func stackedPresets(_ layout: TodayLayout) -> some View {
        VStack(spacing: 10) {
            ForEach(TodayPreset.allCases, id: \.self) { presetButton($0, layout: layout, shrinks: true) }
        }
    }

    /// Côte à côte, le nom garde sa largeur : s'il ne tient pas, les boutons
    /// s'empilent. Empilé, il rétrécit plutôt que de sortir de la capsule.
    private func presetButton(_ preset: TodayPreset, layout: TodayLayout, shrinks: Bool) -> some View {
        let isCurrent = preset == layout.preset
        return Button { change(layout, to: preset.layout) } label: {
            HStack(spacing: 6) {
                if isCurrent { Image(systemName: "checkmark").accessibilityHidden(true) }
                Text(verbatim: TodayLayoutText.name(preset))
                    .lineLimit(1)
                    .minimumScaleFactor(shrinks ? 0.6 : 1)
                    .fixedSize(horizontal: !shrinks, vertical: false)
            }
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background { PieceFill(Capsule(), isCurrent ? Brand.waterTint : Brand.glassControl, felt: FeltFill(.capsule, isCurrent ? \.keyStrong : \.key)) }
            .overlay { GlassRim(Capsule(), isCurrent ? Brand.waterLight.opacity(0.85) : Brand.glassControlRim) }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityValue(Text(verbatim: TodayLayoutText.summary(preset, showsStreak: manager.showStreak)))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    // MARK: - Blocs

    /// Une ligne de bloc. Aux tailles d'accessibilité, le nom prend toute sa
    /// ligne et les commandes passent dessous (spec Correctifs perso § 3) :
    /// rien n'est écrasé. VoiceOver lit le nom sur l'interrupteur.
    private func row(_ block: TodayBlock, layout: TodayLayout) -> some View {
        let isShown = Binding(get: { layout.isVisible(block) },
                              set: { save(layout.setting(block, visible: $0)) })
        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        symbol(block)
                        Text(verbatim: Self.name(block))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityHidden(true)
                    }
                    HStack(spacing: 8) {
                        Toggle(isOn: isShown) { Text(verbatim: Self.name(block)) }
                            .labelsHidden()
                            .tint(Brand.action)
                        Spacer(minLength: 0)
                        moveButtons(block, layout: layout)
                    }
                }
                .padding(.vertical, 8)
            } else {
                HStack(spacing: 8) {
                    symbol(block)
                    Toggle(isOn: isShown) { Text(verbatim: Self.name(block)) }
                        .tint(Brand.action)
                    moveButtons(block, layout: layout)
                }
            }
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark)
        .frame(minHeight: 48)
    }

    private func symbol(_ block: TodayBlock) -> some View {
        Image(systemName: Self.symbol(block))
            .frame(width: 24)
            .foregroundStyle(Brand.labelOnDark2)
            .accessibilityHidden(true)
    }

    /// « Monter » et « Descendre », pour les blocs déplaçables seulement.
    @ViewBuilder
    private func moveButtons(_ block: TodayBlock, layout: TodayLayout) -> some View {
        if block.isMovable {
            moveButton(block, by: -1, layout: layout)
            moveButton(block, by: 1, layout: layout)
        }
    }

    private func moveButton(_ block: TodayBlock, by offset: Int, layout: TodayLayout) -> some View {
        let enabled = layout.canMove(block, by: offset)
        let title = offset < 0
            ? String(localized: "Move Up: %@", comment: "Edit mode of Today: VoiceOver label; %@ is a block name")
            : String(localized: "Move Down: %@", comment: "Edit mode of Today: VoiceOver label; %@ is a block name")
        return Button { change(layout, to: layout.moving(block, by: offset)) } label: {
            Image(systemName: offset < 0 ? "chevron.up" : "chevron.down")
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 36, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
        .accessibilityLabel(String(format: title, Self.name(block)))
    }

    /// Un geste sans retour propre, contrairement aux interrupteurs. Rien si
    /// la disposition est déjà celle-là.
    private func change(_ layout: TodayLayout, to newLayout: TodayLayout) {
        guard newLayout != layout else { return }
        save(newLayout)
        changeCount += 1
    }

    private func save(_ layout: TodayLayout) {
        layoutRaw = layout.encoded()
    }

    static func name(_ block: TodayBlock) -> String {
        switch block {
        case .drinks: String(localized: "Today's Drinks",
                             comment: "Today: the drinks row under the ring, and its block name in edit mode")
        // Clé partagée avec Réglages › Série et la feuille de la série.
        case .streak: String(localized: "Streak", comment: "Streak title: section, sheet or KPI label")
        case .challenge: String(localized: "Challenge Pill", comment: "Edit mode of Today: block name")
        case .bonus: String(localized: "Goal Bonus Plates", comment: "Edit mode of Today: block name")
        case .log: String(localized: "Log Preview", comment: "Edit mode of Today: block name")
        case .holdButton: String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
        }
    }

    static func symbol(_ block: TodayBlock) -> String {
        switch block {
        case .drinks: "cup.and.saucer.fill"
        case .streak: "drop.circle"
        case .challenge: "flag.fill"
        case .bonus: "plus.circle.fill"
        case .log: "list.bullet"
        case .holdButton: "hand.tap.fill"
        }
    }

    // MARK: - Boisson du maintien

    /// Les boissons visibles (eau comprise), plus la boisson actuelle si elle est masquée.
    private var holdDrinkPicker: some View {
        let current = manager.holdDrink(raw: holdDrinkRaw)
        let choices = manager.holdDrinkChoices(raw: holdDrinkRaw)
        return VStack(alignment: .leading, spacing: 0) {
            heading(Text("Hold to Add", comment: "Button to add water continuously while pressed"))
            LabeledContent {
                Picker(selection: Binding(get: { current.id },
                                          set: { holdDrinkRaw = TodayLayout.holdDrinkRaw(forChoice: $0) })) {
                    ForEach(choices) { drink in
                        Label(manager.drinkName(drink), systemImage: drink.symbol).tag(drink.id)
                    }
                } label: {
                    Text("Drink", comment: "Label: the drink type of a preset")
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Brand.waterLight)
            } label: {
                Text("Drink", comment: "Label: the drink type of a preset")
            }
            .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .frame(minHeight: 44)
        }
    }

    // MARK: - Habillage

    private func heading(_ text: Text) -> some View {
        text
            .font(BrandFonts.text(13, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, 4)
    }

    private var hairline: some View {
        Rectangle().fill(Brand.hairline).frame(height: 1)
    }
}

/// « Terminé » en capsule de verre : ferme le mode Modifier (même habillage
/// que `SheetDoneButton`, sans `dismiss`).
struct EditDoneButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Done", comment: "Onboarding navigation")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background { PieceFill(Capsule(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
                .overlay { GlassRim(Capsule(), Brand.glassControlRim) }
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}
