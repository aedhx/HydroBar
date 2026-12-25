//
//  FeltPopover.swift
//  HydroBarUI
//
//  La Feutrine dans le popover du Mac (spec 2026-12-24 § 2) : ses couleurs, ses
//  boutons, ses champs et ses plaques, à la densité du Mac. Sous le Verre, chaque
//  élément rend exactement ce qu'il rendait avant : la matière ne se mêle
//  jamais aux vues du système, elle les remplace.
//

#if os(macOS)
import SwiftUI

// MARK: - Les couleurs

/// La couleur du système sous le Verre ; celle de la palette sous la Feutrine.
struct ThemedColor: ShapeStyle {
    let glass: Color
    private let day, night: FeltTone

    init(_ glass: Color, _ role: KeyPath<FeltPalette, FeltTone>) {
        (self.glass, day, night) = (glass, FeltPalette.day[keyPath: role], FeltPalette.night[keyPath: role])
    }

    func resolve(in environment: EnvironmentValues) -> Color {
        guard environment.isFelt else { return glass }
        return Color(environment.colorScheme == .dark ? night : day)
    }
}

/// `.secondary` sous le Verre, la deuxième encre sous la Feutrine.
struct ThemedNote: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        environment.isFelt ? AnyShapeStyle(Color(FeltPalette.of(environment.colorScheme).ink2)) : AnyShapeStyle(.secondary)
    }
}

/// La même chose là où il faut une vraie couleur : les graphiques et les cases.
struct ThemedTones: DynamicProperty {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    func callAsFunction(_ glass: Color, _ role: KeyPath<FeltPalette, FeltTone>) -> Color {
        isFelt ? Color(FeltPalette.of(scheme)[keyPath: role]) : glass
    }
}

extension Theme {
    /// Une icône ou un repère couleur d'eau.
    static let mark = ThemedColor(water, \.accent)
    /// Un texte secondaire : le gris vibrant du système sous le Verre (`Color.secondary` n'en a pas le relief).
    static let note = ThemedNote()
}

extension FeltSeam.Style {
    /// Les coutures du popover : plus fines et plus près du bord que sur l'iPhone.
    static let popoverCard = FeltSeam.Style(gap: 5.5, width: 1.5, dash: [8, 7], drop: 0.8)
    static let popoverButton = FeltSeam.Style(gap: 4.5, width: 1.5, dash: [6, 5], drop: 0.8)
}

/// Les découpes du popover.
enum FeltPopover {
    static let card: CGFloat = 18, plate: CGFloat = 12, key: CGFloat = 10
    /// Du bord du popover à celui de la grande carte. Le contenu garde sa marge de 20 points : ni ses
    /// textes ni sa hauteur ne changent d'un thème à l'autre.
    static let margin: CGFloat = 6
}

// MARK: - Les pièces

/// La grande carte cousue, sous Aujourd'hui, les statistiques et l'éditeur du déclic. La condition est
/// dans le fond, jamais autour du contenu : changer de thème ne perd rien de ce qu'il tient.
struct PopoverCard: ViewModifier {
    /// Ce qu'une barre de défilement toujours visible prend à droite du contenu : la carte passe dessous.
    var gutter: CGFloat = 0
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        content.background {
            if isFelt {
                FeltFill(.rounded(FeltPopover.card), \.card, grain: FeltFill.cardGrain)
                    .overlay { FeltSeam(radius: FeltPopover.card, style: .popoverCard, \.cardStitch) }
                    .padding(FeltPopover.margin)
                    .padding(.trailing, -gutter)
            }
        }
    }
}

/// Le fond des plaques du popover : la teinte d'eau du Verre, ou une pièce de feutrine miel.
struct PopoverPlate: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        content
            .background(isFelt ? AnyShapeStyle(.clear) : AnyShapeStyle(Theme.presetFill))
            .cornerRadius(isFelt ? 0 : Theme.Radius.control)
            .background { if isFelt { FeltFill(.rounded(FeltPopover.plate), \.plate) } }
    }
}

// MARK: - Les boutons

/// L'anneau du clavier : celui du système, à demi transparent, se perdrait sur la feutrine. Un trait
/// plein, à 3:1 partout. À poser autour du bouton : son style ne sait pas, sur Mac, s'il a le clavier.
private struct FeltFocusRing: ViewModifier {
    let radius: CGFloat
    var gap: CGFloat = 3
    /// Nil : la couleur de la palette.
    var tone: FeltTone?
    @FocusState private var isFocused: Bool
    @Environment(\.showsEveryFocusRing) private var showsEvery

    func body(content: Content) -> some View {
        content
            .contentShape(.focusEffect, RoundedRectangle(cornerRadius: radius))
            .focused($isFocused)
            // Le nôtre remplace celui du système, jamais aucun des deux.
            .focusEffectDisabled(isFocused)
            .overlay { if isFocused || showsEvery { FeltFocusOutline(radius: radius, gap: gap, tone: tone) } }
            .zIndex(isFocused ? 1 : 0)
    }
}

struct FeltFocusOutline: View {
    let radius: CGFloat
    var gap: CGFloat = 3
    var tone: FeltTone?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        RoundedRectangle(cornerRadius: radius + gap)
            .strokeBorder(Color(tone ?? FeltPalette.of(scheme).skyAccent), lineWidth: 2)
            .padding(-gap)
            .allowsHitTesting(false)
            .preference(key: FeltFocusCount.self, value: 1)
    }
}

/// Combien d'anneaux sont dessinés : les tests les comparent aux boutons.
struct FeltFocusCount: PreferenceKey {
    static let defaultValue = 0
    static func reduce(value: inout Int, nextValue: () -> Int) { value += nextValue() }
}

extension EnvironmentValues {
    /// Hors écran, aucun bouton ne prend le clavier : les tests demandent tous les anneaux à la fois.
    @Entry var showsEveryFocusRing = false
}

/// Un bouton du système (« Annuler », « Boire 30 cl ») taillé dans la feutrine, à la même hauteur.
struct FeltPopoverButtonStyle: ButtonStyle {
    /// Le geste qui conclut : bleu, texte blanc.
    var isMain = false

    func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, isMain: isMain) }

    private struct Face: View {
        let configuration: Configuration
        let isMain: Bool
        @Environment(\.controlSize) private var controlSize
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            let isSmall = controlSize == .small || controlSize == .mini, palette = FeltPalette.of(scheme)
            let points: CGFloat = isSmall ? 11 : 13
            ZStack {
                // La hauteur du système, qui n'est pas plus gras : une icône y mesure parfois un point de moins ou de plus.
                configuration.label.font(.system(size: points)).fixedSize().frame(width: 0).hidden()
                configuration.label.font(.system(size: points, weight: isMain ? .semibold : .medium)).frame(height: 0)
            }
                .foregroundStyle(isMain ? Color.white : Color(palette.ink))
                .lineLimit(1)
                .padding(.horizontal, isSmall ? 10 : 12)
                .padding(.vertical, isSmall ? 3 : 4)
                .background { FeltFill(.rounded(7), fill, lift: .badge) }
                .opacity(isEnabled ? 1 : 0.5)
                .contentShape(Rectangle())
        }

        private var fill: KeyPath<FeltPalette, FeltTone> {
            isMain ? (configuration.isPressed ? \.actionPressed : \.action) : (configuration.isPressed ? \.keyStrong : \.key)
        }
    }
}

/// Un bouton sans fond : il pâlit sous le clic.
private struct FeltPlainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct PopoverFocusRing: ViewModifier {
    let radius, gap: CGFloat
    let tone: FeltTone?
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt { content.modifier(FeltFocusRing(radius: radius, gap: gap, tone: tone)) } else { content }
    }
}

private struct PopoverPlainButton: ViewModifier {
    let radius, gap: CGFloat
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content.buttonStyle(FeltPlainButtonStyle()).modifier(FeltFocusRing(radius: radius, gap: gap))
        } else {
            content.buttonStyle(.plain)
        }
    }
}

/// Un menu qui se présente comme un bouton du popover ; sous le Verre, celui du système.
private struct PopoverMenuButton: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt { content.menuStyle(.button).menuIndicator(.hidden).popoverButton() } else { content }
    }
}

private struct PopoverButton: ViewModifier {
    let isMain: Bool
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content.buttonStyle(FeltPopoverButtonStyle(isMain: isMain)).modifier(FeltFocusRing(radius: 7))
        } else {
            content
        }
    }
}

extension View {
    /// `.buttonStyle(.plain)`, avec un anneau de clavier qui se voit sur la feutrine.
    func popoverPlainButton(radius: CGFloat = 5, gap: CGFloat = 3) -> some View { modifier(PopoverPlainButton(radius: radius, gap: gap)) }

    /// L'anneau de clavier seul, pour un menu ou un bouton qui garde son style. `gap` : ce dont il déborde.
    func popoverFocusRing(radius: CGFloat = 5, gap: CGFloat = 3, tone: FeltTone? = nil) -> some View {
        modifier(PopoverFocusRing(radius: radius, gap: gap, tone: tone))
    }

    /// Un bouton du système dans le popover, avec le même anneau de clavier. `isMain` : celui qui conclut un formulaire.
    func popoverButton(isMain: Bool = false) -> some View { modifier(PopoverButton(isMain: isMain)) }

    /// Le même, pour un menu. Un seul texte pour étiquette, chevron compris : le menu fait un bouton de chacune de ses vues.
    func popoverMenuButton() -> some View { modifier(PopoverMenuButton()) }

    /// Le champ à bordure du système, ou un creux dans la feutrine, à la même hauteur.
    func popoverField() -> some View { modifier(PopoverField()) }

    /// La date et l'heure : le champ du système, dont le fond blanc ou noir disparaît dans la feutrine.
    func popoverDateField() -> some View { modifier(PopoverDateField()) }
}

// MARK: - Les champs

/// Multiplié, le blanc devient la couleur du dessous ; en superposition, le noir aussi. L'encre reste.
private struct PopoverDateField: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if isFelt { content.blendMode(scheme == .dark ? .screen : .multiply) } else { content }
    }
}

private struct PopoverField: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        if isFelt {
            let palette = FeltPalette.of(scheme), well = RoundedRectangle(cornerRadius: 6)
            content
                .textFieldStyle(.plain)
                .focused($isFocused)
                .foregroundStyle(Color(palette.ink))
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(well.fill(Color(palette.well)))
                .overlay(well.strokeBorder(Color(isFocused ? palette.accent : palette.hairline), lineWidth: isFocused ? 2 : 1))
        } else {
            content.textFieldStyle(.roundedBorder)
        }
    }
}
#endif
