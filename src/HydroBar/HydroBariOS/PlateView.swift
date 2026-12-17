//
//  PlateView.swift
//  HydroBariOS
//
//  La plaque unique de l'iPhone (spec Cartes et plaques § 6) : icône, titre,
//  phrase, ✕, contenu en plus et un bouton d'action pleine largeur. Se
//  balaie vers la gauche pour l'écarter.
//

import SwiftUI

struct PlateView<Extra: View>: View {
    let symbol: String
    let symbolColor: Color
    let title: String
    let message: String
    let actionTitle: String
    let onAction: () -> Void
    let onDismiss: () -> Void
    @ViewBuilder var extra: () -> Extra

    /// Décalage en cours de geste : revient seul à 0 si le geste est annulé.
    @GestureState private var dragX: CGFloat = 0
    @GestureState private var isDragging = false
    /// Où le doigt a lâché la plaque écartée : la sortie part de là.
    @State private var dismissX: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static var dismissTitle: String {
        String(localized: "No Thanks", comment: "Preset suggestion: dismiss")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(symbolColor)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Brand.pillFill))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: title)
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark)
                    Text(verbatim: message)
                        .font(BrandFonts.text(13.5, relativeTo: .footnote))
                        .foregroundStyle(Brand.labelOnDark2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Brand.labelOnDark2)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: Self.dismissTitle))
            }
            extra()
            Button(action: onAction) {
                Text(verbatim: actionTitle)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.action))
            }
            .buttonStyle(PressableStyle())
            .padding(.trailing, 6)
        }
        .padding(.init(top: 12, leading: 14, bottom: 12, trailing: 8))
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(.plate, tint: .raised)
        .offset(x: dragX + dismissX)
        // Le retour en place est un ressort, sauf avec Réduire les animations.
        .animation(reduceMotion ? nil : Brand.springy, value: isDragging)
        .gesture(swipe)
        .accessibilityAction(named: Text(verbatim: Self.dismissTitle)) { onDismiss() }
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($isDragging) { _, state, _ in state = true }
            .updating($dragX) { value, state, _ in
                guard abs(value.translation.width) >= abs(value.translation.height) else {
                    state = 0
                    return
                }
                state = min(0, value.translation.width)
            }
            .onEnded { value in
                let dx = value.translation.width
                guard abs(dx) >= abs(value.translation.height),
                      dx < -80 || value.predictedEndTranslation.width < -160 else { return }
                HapticsService.shared.play(HapticPatterns.undo)
                dismissX = min(0, dx)
                onDismiss()
            }
    }
}

extension PlateView where Extra == EmptyView {
    init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String,
         onAction: @escaping () -> Void, onDismiss: @escaping () -> Void) {
        self.init(symbol: symbol, symbolColor: symbolColor, title: title, message: message,
                  actionTitle: actionTitle, onAction: onAction, onDismiss: onDismiss) { EmptyView() }
    }
}
