//
//  PresetKey.swift
//  HydroBariOS
//
//  Touche de preset de l'écran Aujourd'hui (spec § 6, point 2).
//

import SwiftUI

/// Une touche de preset dans le style du site : teinte d'eau à 25 %, filet
/// intérieur blanc à 14 %, chiffres en Instrument Sans gras ; une touche
/// typée porte en plus la pastille de sa boisson au-dessus du volume. Au
/// tap, elle s'allume en bleu action 0,35 s, ajoute la quantité et lance une
/// goutte vers l'anneau. Un appui long ouvre le menu des boissons visibles
/// (celles des pastilles du formulaire, eau comprise) : le même volume, dans
/// la boisson choisie, compté par son coefficient. VoiceOver y accède par
/// des actions personnalisées.
///
/// `onAdd` reçoit le centre de la touche dans l'espace de coordonnées nommé
/// `"today"` (posé par TodayView), d'où part la goutte.
struct PresetKey: View {
    @ObservedObject var manager: HydrationManager
    let preset: QuickPreset
    /// Vrai si une touche de la rangée est typée : chaque touche réserve
    /// alors la place de la pastille, pour aligner les volumes. Une rangée
    /// d'eau seule garde les touches d'avant, à l'identique.
    let reservesBadgeRow: Bool
    /// La prise ajoutée (toucher ou menu) : l'écran propose « Annuler ».
    let onAdded: (IntakeEvent) -> Void
    let onAdd: (CGPoint) -> Void
    /// La pastille de la boisson suit la taille du texte (Dynamic Type).
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = 18
    /// Vrai pendant 0,35 s après un tap : la touche passe en bleu action.
    @State private var flash = false
    /// Incrémenté à chaque tap : déclenche le retour haptique et relance
    /// le minuteur du flash (un second tap rapide le prolonge).
    @State private var taps = 0
    @State private var center: CGPoint = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(manager: HydrationManager, preset: QuickPreset, reservesBadgeRow: Bool = false,
         onAdded: @escaping (IntakeEvent) -> Void = { _ in },
         onAdd: @escaping (CGPoint) -> Void) {
        self.manager = manager
        self.preset = preset
        self.reservesBadgeRow = reservesBadgeRow
        self.onAdded = onAdded
        self.onAdd = onAdd
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let amount = manager.displayValue(for: preset.ml)
        Button {
            add(manager.drink(withID: preset.drinkID))
        } label: {
            VStack(spacing: 2) {
                // L'eau reste sans icône. Une touche typée porte la pastille
                // de sa boisson au-dessus du volume (spec § 3.4), lisible
                // aussi sur le flash bleu.
                if !preset.isWater {
                    DrinkBadge(drink: manager.drink(withID: preset.drinkID), diameter: badgeSize)
                } else if reservesBadgeRow {
                    Color.clear.frame(width: badgeSize, height: badgeSize)
                }
                Text(verbatim: amount)
                    .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, reservesBadgeRow ? 7 : 0)
            // Même hauteur pour toutes les touches de la rangée (TodayView
            // fige la hauteur de la rangée sur la plus haute).
            .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
            .background(shape.fill(flash ? Brand.action : Brand.waterTint))
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        // L'aperçu de l'appui long suit les coins arrondis de la touche.
        .contentShape(.contextMenuPreview, shape)
        .contextMenu {
            Section(amount) {
                ForEach(manager.visibleDrinks) { drink in
                    Button { add(drink) } label: {
                        // DrinkBadge ne se dessine pas dans un menu système :
                        // le symbole de la boisson le remplace.
                        Label(manager.drinkName(drink), systemImage: drink.symbol)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.2), value: flash)
        .onGeometryChange(for: CGPoint.self) { proxy in
            let frame = proxy.frame(in: .named("today"))
            return CGPoint(x: frame.midX, y: frame.midY)
        } action: { center = $0 }
        .task(id: taps) {
            guard flash else { return }
            // Un nouveau tap annule cette attente : seul le dernier éteint la touche.
            do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
            flash = false
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                   manager.presetTitle(preset)))
        .accessibilityActions {
            ForEach(manager.visibleDrinks) { drink in
                Button(drinkActionTitle(drink, amount: amount)) { add(drink) }
            }
        }
    }

    /// Le tap (boisson de la touche) et le menu (boisson choisie) passent par
    /// l'ajout typé du manager.
    private func add(_ drink: DrinkKind) {
        if let event = manager.addDrink(amount: preset.ml, drink: drink) { onAdded(event) }
        flash = true
        taps += 1
        onAdd(center)
    }

    /// « Ajouter 20 cl · Café » : les formats de la touche typée.
    private func drinkActionTitle(_ drink: DrinkKind, amount: String) -> String {
        let title = String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                           amount, manager.drinkName(drink))
        return String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"), title)
    }
}
