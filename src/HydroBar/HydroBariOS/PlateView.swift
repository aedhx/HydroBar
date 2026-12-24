//
//  PlateView.swift
//  HydroBariOS
//
//  La plaque unique de l'iPhone (spec Cartes et plaques § 6) : icône, titre,
//  phrase, ✕, contenu en plus et un bouton d'action pleine largeur. Se
//  balaie vers la gauche pour l'écarter. La plaque « Pourquoi » n'a pas de
//  bouton d'action : ses cinq choix (le contenu en plus) en tiennent lieu
//  (spec Accueil « Et aussi » § 7 a).
//

import SwiftUI

struct PlateView<Extra: View>: View {
    let symbol: String
    let symbolColor: Color
    let title: String
    let message: String
    /// Le bouton pleine largeur ; `nil` quand `extra` porte déjà les choix.
    let actionTitle: String?
    let onAction: () -> Void
    let onDismiss: () -> Void
    /// Ce que VoiceOver dit de ✕ et de l'action d'accessibilité ; « Non merci » par défaut.
    let dismissTitle: String?
    @ViewBuilder var extra: () -> Extra

    /// Décalage en cours de geste : revient seul à 0 si le geste est annulé.
    @GestureState private var dragX: CGFloat = 0
    @GestureState private var isDragging = false
    /// Où le doigt a lâché la plaque écartée : la sortie part de là.
    @State private var dismissX: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFelt) private var isFelt

    init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String?,
         onAction: @escaping () -> Void, onDismiss: @escaping () -> Void, dismissTitle: String? = nil,
         @ViewBuilder extra: @escaping () -> Extra) {
        self.symbol = symbol
        self.symbolColor = symbolColor
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.onAction = onAction
        self.onDismiss = onDismiss
        self.dismissTitle = dismissTitle
        self.extra = extra
    }

    private static var defaultDismissTitle: String {
        String(localized: "No Thanks", comment: "Preset suggestion: dismiss")
    }

    private var dismissLabel: String { dismissTitle ?? Self.defaultDismissTitle }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isFelt ? Brand.labelOnBadge : symbolColor)
                    .frame(width: 34, height: 34)
                    .background { PieceFill(Circle(), Brand.pillFill, felt: FeltFill(.capsule, \.badge, lift: .badge)) }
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
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Brand.labelOnDark2)
                        .frame(width: 26, height: 26)
                        .background { if !isFelt { Circle().fill(Brand.labelOnDark.opacity(0.10)) } }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: dismissLabel))
            }
            extra()
            if let actionTitle {
                Button(action: onAction) {
                    Text(verbatim: actionTitle)
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnAction)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            PieceFill(RoundedRectangle(cornerRadius: 12, style: .continuous), Brand.action,
                                      felt: FeltFill(.rounded(12), \.action))
                        }
                }
                .buttonStyle(PressableStyle())
                .padding(.trailing, 6)
            }
        }
        .padding(.init(top: 12, leading: 14, bottom: 12, trailing: 8))
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(.plate, tint: .raised)
        .offset(x: dragX + dismissX)
        // Le retour en place est un ressort, sauf avec Réduire les animations.
        .animation(reduceMotion ? nil : Brand.springy, value: isDragging)
        .gesture(swipe)
        .accessibilityAction(named: Text(verbatim: dismissLabel)) { onDismiss() }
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
    init(symbol: String, symbolColor: Color, title: String, message: String, actionTitle: String?,
         onAction: @escaping () -> Void, onDismiss: @escaping () -> Void, dismissTitle: String? = nil) {
        self.init(symbol: symbol, symbolColor: symbolColor, title: title, message: message,
                  actionTitle: actionTitle, onAction: onAction, onDismiss: onDismiss,
                  dismissTitle: dismissTitle) { EmptyView() }
    }
}
