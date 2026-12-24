//
//  PresetKey.swift
//  HydroBariOS
//
//  Touche de preset de l'écran Aujourd'hui (spec § 6, point 2).
//

import SwiftUI

/// Une touche de preset dans le style du site : teinte d'eau à 25 %, filet
/// intérieur blanc à 14 %, chiffres en Instrument Sans gras ; chaque touche,
/// l'eau comprise, porte la pastille de sa boisson au-dessus du volume (spec
/// Correctifs perso § 4). Au tap, elle s'allume en bleu action 0,35 s, ajoute la quantité et lance une
/// goutte vers l'anneau. Un appui long ouvre le menu des boissons visibles
/// (celles des pastilles du formulaire, eau comprise) : le même volume, dans
/// la boisson choisie, compté par son coefficient. VoiceOver y accède par
/// des actions personnalisées.
///
/// En mode Modifier (spec Personnalisation § 3.2), la touche porte un
/// crayon : la toucher ouvre son éditeur, sans rien ajouter, sans menu.
///
/// `onAdd` reçoit le centre de la touche dans l'espace de coordonnées nommé
/// `"today"` (posé par TodayView), d'où part la goutte.
struct PresetKey: View {
    @ObservedObject var manager: HydrationManager
    let preset: QuickPreset
    let isEditing: Bool
    let onEdit: () -> Void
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
    @Environment(\.isFelt) private var isFelt

    private static let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    init(manager: HydrationManager, preset: QuickPreset,
         isEditing: Bool = false, onEdit: @escaping () -> Void = {},
         onAdded: @escaping (IntakeEvent) -> Void = { _ in },
         onAdd: @escaping (CGPoint) -> Void) {
        self.manager = manager
        self.preset = preset
        self.isEditing = isEditing
        self.onEdit = onEdit
        self.onAdded = onAdded
        self.onAdd = onAdd
    }

    var body: some View {
        if isEditing {
            editingKey
        } else {
            liveKey
        }
    }

    // MARK: - Touche

    /// Le dessus de la touche : pastille de la boisson et volume.
    private func face(isLit: Bool = false) -> some View {
        VStack(spacing: 2) {
            // Chaque touche porte la pastille de sa boisson, l'eau comprise :
            // la rangée reste homogène, lisible aussi sur le flash bleu.
            DrinkBadge(drink: manager.drink(withID: preset.drinkID), diameter: badgeSize)
            Text(verbatim: manager.displayValue(for: preset.ml))
                .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                .monospacedDigit()
                .foregroundStyle(isLit ? Brand.labelOnAction : Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 7)
        // Même hauteur pour toutes les touches de la rangée (la rangée
        // fige sa hauteur sur la plus haute).
        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
        .background {
            if isFelt {
                // Deux pièces l'une sur l'autre : l'éclat fond de l'une à l'autre.
                FeltFill(.key, \.key).overlay { FeltFill(.key, \.action).opacity(isLit ? 1 : 0) }
            } else {
                Self.shape.fill(isLit ? Brand.action : Brand.waterTint)
            }
        }
        .overlay { GlassRim(Self.shape, Brand.keyRim) }
        .contentShape(Self.shape)
    }

    private var liveKey: some View {
        let amount = manager.displayValue(for: preset.ml)
        return Button {
            add(manager.drink(withID: preset.drinkID))
        } label: {
            face(isLit: flash)
        }
        .buttonStyle(PressableStyle())
        // L'aperçu de l'appui long suit les coins arrondis de la touche.
        .contentShape(.contextMenuPreview, Self.shape)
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
        .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                   manager.presetTitle(preset)))
        .accessibilityActions {
            ForEach(manager.visibleDrinks) { drink in
                Button(drinkActionTitle(drink, amount: amount)) { add(drink) }
            }
        }
    }

    /// En mode Modifier : le même dessus, un crayon, et l'éditeur au toucher.
    private var editingKey: some View {
        Button(action: onEdit) {
            face()
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Brand.labelOnAction, Brand.action)
                        .offset(x: 6, y: -6)
                        .accessibilityHidden(true)
                }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(format: String(localized: "Edit Key %@",
                                                  comment: "Edit mode of Today: VoiceOver label of a key; %@ is the key (amount, drink)"),
                                   manager.presetTitle(preset)))
    }

    // MARK: - Ajout

    /// Le tap (boisson de la touche) et le menu (boisson choisie) passent par
    /// l'ajout typé du manager.
    private func add(_ drink: DrinkKind) {
        // Défense en profondeur : en mode Modifier, aucun chemin n'ajoute.
        guard !isEditing else { return }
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
