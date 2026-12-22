//
//  ValidatedNumberField.swift
//  HydroBar
//
//  Saisie numérique des réglages, validée et bornée.
//

import SwiftUI

/// Champ numérique validé.
///
/// La valeur n'est appliquée qu'à la validation — touche Entrée ou perte du
/// focus — et seulement si elle est dans les bornes. Sinon le champ revient à la
/// dernière valeur valide et indique les bornes acceptées.
///
/// Les champs qu'il remplace écrivaient à **chaque frappe**, sans aucune borne.
/// Deux plantages en découlaient : un objectif de 0 (taper « 0 » comme premier
/// caractère de « 0,5 L », cf. AUDIT § P0-2) et un intervalle de rappel de
/// 0 minute, refusé par le système pour un déclencheur répétitif.
struct ValidatedNumberField: View {
    /// Valeur courante, dans l'unité affichée. `nil` : champ vide, permis
    /// seulement avec `onClear`.
    let value: Double?
    /// Bornes acceptées, dans l'unité affichée.
    let range: ClosedRange<Double>
    /// Mise en forme de la valeur dans le champ.
    let format: (Double) -> String
    var alignment: TextAlignment = .leading
    /// Largeur du champ seul. Les bornes rappelées en cas de refus gardent
    /// alors leur propre largeur, au lieu de se replier sous un champ étroit.
    var fieldWidth: CGFloat?
    /// Unité affichée à droite du champ.
    var suffix: String?
    /// Unité de la valeur, pour un volume : si elle change pendant la saisie,
    /// le nombre tapé est converti au lieu d'être relu dans la nouvelle.
    var unit: AppUnit?
    /// Sans bordure : le champ se fond dans ce qui le porte (grand chiffre de
    /// l'objectif, touche de preset), sur un fond qui s'entoure de bleu
    /// pendant la saisie.
    var isBordered = true
    /// Texte grisé d'un champ vide : la valeur qui s'applique sans saisie.
    var placeholder: String?
    /// Appelée quand le champ est vidé. Sans elle, un champ vidé revient à sa
    /// valeur.
    var onClear: (() -> Void)?
    /// Le refus est signalé ailleurs (plusieurs champs étroits côte à côte) :
    /// le champ n'affiche pas lui-même les bornes.
    var rejection: Binding<Bool>?
    let onCommit: (Double) -> Void

    @State private var text = ""
    /// Dernier texte posé par le champ lui-même : le distingue d'une saisie.
    @State private var shownText = ""
    @State private var draft: UnitDraft?
    @State private var rejected = false
    @FocusState private var isFocused: Bool

    private var currentText: String { value.map(format) ?? "" }

    var body: some View {
        VStack(alignment: alignment == .trailing ? .trailing : .leading, spacing: 2) {
            HStack(spacing: 6) {
                styledField
                    .multilineTextAlignment(alignment)
                    .focused($isFocused)
                    .onSubmit(commit)
                    .onChange(of: isFocused) { _, focused in
                        if !focused { commit() }
                    }
                    .onAppear { show(currentText) }
                    // Fermeture de la feuille pendant la saisie : la valeur
                    // valide est gardée (`commit` ignore un texte inchangé et
                    // rétablit un texte hors bornes).
                    .onDisappear(perform: commit)
                    // Avant le suivi de la valeur, qui change avec l'unité.
                    .onChange(of: unit) { old, new in
                        guard let old, let new, old != new else { return }
                        follow(from: old, to: new)
                    }
                    .onChange(of: value) { _, _ in
                        // Ne pas écraser ce que l'utilisateur est en train de taper.
                        if !isFocused { show(currentText) }
                    }
                    .frame(width: fieldWidth)

                if let suffix {
                    Text(verbatim: suffix)
                        .foregroundStyle(.secondary)
                }
            }

            if rejected, rejection == nil {
                Text(Self.boundsHint(range: range, format: format))
                    .font(Theme.Font.footnote)
                    .foregroundColor(.orange)
                    .fixedSize(horizontal: fieldWidth != nil, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var styledField: some View {
        let field = TextField("", text: $text, prompt: placeholder.map { Text(verbatim: $0) })
            #if os(iOS)
            .keyboardType(.decimalPad)
            #endif
        if isBordered {
            field.textFieldStyle(.roundedBorder)
        } else {
            let well = RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous)
            field
                .textFieldStyle(.plain)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(well.fill(Color.primary.opacity(0.07)))
                .overlay(well.strokeBorder(Theme.water, lineWidth: isFocused ? 2 : 0))
        }
    }

    static func boundsHint(range: ClosedRange<Double>, format: (Double) -> String) -> String {
        String(format: String(localized: "Between %@ and %@",
                              comment: "Validation hint for a numeric field; %@ are the bounds"),
               format(range.lowerBound), format(range.upperBound))
    }

    private func show(_ newText: String) {
        text = newText
        shownText = newText
        draft = nil
    }

    private func follow(from old: AppUnit, to new: AppUnit) {
        // Rien de tapé : la valeur enregistrée, dans la nouvelle unité.
        guard text != shownText else { return show(currentText) }
        // Un champ vidé le reste : la validation en décidera.
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        guard let next = UnitDraft.following(draft, text: text, from: old, to: new) else { return show(currentText) }
        // Reste une saisie : bornée et écrite à la validation.
        draft = next
        text = next.shown
    }

    private func setRejected(_ value: Bool) {
        rejected = value
        rejection?.wrappedValue = value
    }

    private func commit() {
        // Entrer puis sortir d'un champ sans le modifier ne doit rien écrire :
        // une valeur arrondie à l'affichage (6,76 oz) serait sinon réécrite et
        // dériverait un peu plus à chaque passage.
        guard text != currentText else {
            setRejected(false)
            show(currentText)
            return
        }
        let isEmpty = text.trimmingCharacters(in: .whitespaces).isEmpty
        if isEmpty, let onClear {
            setRejected(false)
            show("")
            onClear()
            return
        }
        guard let parsed = NumberInput.parse(text), range.contains(parsed) else {
            setRejected(!isEmpty)
            show(currentText)
            return
        }
        setRejected(false)
        onCommit(parsed)
        show(format(parsed))
    }
}
