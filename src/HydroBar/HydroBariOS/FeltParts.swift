//
//  FeltParts.swift
//  HydroBariOS
//
//  Les pièces communes aux écrans de l'iPhone : le bouton secondaire, le panneau
//  posé dans une carte et le choix à cocher. Sous le Verre, les voiles et les
//  filets d'avant ; sous la Feutrine, des pièces découpées, sans couture.
//

import SwiftUI

extension View {
    /// Le fond d'un bouton secondaire : `glassControl` et son filet, ou une pièce bleu pâle.
    func secondaryPiece(_ shape: some InsettableShape, felt: FeltShape) -> some View {
        background { PieceFill(shape, Brand.glassControl, felt: FeltFill(felt, \.key)) }
            .overlay { GlassRim(shape, Brand.glassControlRim) }
    }

    /// Le fond d'un panneau posé dans une carte : une vitre à peine claire, ou une plaque de feutrine.
    func panelPiece() -> some View {
        background { PieceFill(RoundedRectangle(cornerRadius: 18, style: .continuous), Brand.inset, felt: FeltFill(.plate, \.plate)) }
    }

    /// Le fond d'un choix à cocher : le liseré d'eau du Verre, ou une pièce qui se fonce une fois choisie.
    func choicePiece(radius: CGFloat, isChosen: Bool) -> some View {
        modifier(ChoicePiece(radius: radius, isChosen: isChosen))
    }
}

private struct ChoicePiece: ViewModifier {
    let radius: CGFloat
    let isChosen: Bool
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if isFelt {
            content.background {
                FeltFill(.rounded(radius), \.key).overlay { FeltFill(.rounded(radius), \.keyStrong).opacity(isChosen ? 1 : 0) }
            }
        } else {
            content
                .background(shape.fill(isChosen ? Brand.waterTint : Brand.inset))
                .overlay {
                    if isChosen {
                        shape.strokeBorder(Brand.waterLight.opacity(0.85), lineWidth: 2)
                    } else {
                        shape.strokeBorder(Brand.keyRim, lineWidth: 1)
                    }
                }
        }
    }
}

/// La coche d'un choix. Sous la Feutrine, le cercle vide se lit sur sa pièce.
struct ChoiceMark: View {
    let isChosen: Bool
    let size: CGFloat
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(isChosen ? Brand.waterLight : Brand.labelOnDark2.opacity(isFelt ? 1 : 0.6))
    }
}

/// Une liste posée sur une carte : sous la Feutrine, ses lignes s'effacent aux
/// deux bouts au lieu d'être tranchées sur le bord effiloché.
struct FeltEdgeFade: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content.mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 8)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 14)
                }
            }
        } else {
            content
        }
    }
}

extension View {
    /// Le petit bouton d'une ligne de formulaire : la capsule du système, ou une pièce pâle.
    func rowButton(_ role: KeyPath<FeltPalette, FeltTone> = \.accent) -> some View { modifier(RowButton(role: role)) }
}

private struct RowButton: ViewModifier {
    let role: KeyPath<FeltPalette, FeltTone>
    @Environment(\.isFelt) private var isFelt
    @Environment(\.hasFeltSettings) private var hasFeltSettings

    func body(content: Content) -> some View {
        if isFelt || hasFeltSettings {
            content.buttonStyle(FeltRowButtonStyle(role: role))
        } else {
            content
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
        }
    }
}

private struct FeltRowButtonStyle: PrimitiveButtonStyle {
    let role: KeyPath<FeltPalette, FeltTone>
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let palette = FeltPalette.of(scheme)
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .fontWeight(.medium)
                .foregroundStyle(Color(palette[keyPath: role]))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                // Dans les Réglages, les mêmes couleurs sans matière : la capsule du système, teintée,
                // ne laissait que 4:1 à son texte la nuit.
                .background { if isFelt { FeltFill(.capsule, \.key, lift: .badge) } else { Capsule().fill(Color(palette.key)) } }
                // La cible dépasse la pièce : 44 pt de haut, sans grandir la ligne.
                .contentShape(Rectangle().inset(by: -8))
        }
        .buttonStyle(PressableStyle())
    }
}
