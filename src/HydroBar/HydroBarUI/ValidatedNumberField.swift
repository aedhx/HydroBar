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

    @State private var field = NumberFieldState()
    @State private var rejected = false
    @FocusState private var isFocused: Bool
    #if os(iOS)
    @Environment(\.hasFeltSettings) private var hasFeltSettings
    @Environment(\.colorScheme) private var scheme
    #endif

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
                    .onAppear { field.show(currentText) }
                    // Fermeture de la feuille pendant la saisie : la valeur
                    // valide est gardée (`commit` ignore un texte inchangé et
                    // rétablit un texte hors bornes).
                    .onDisappear(perform: commit)
                    // Avant le suivi de la valeur, qui change avec l'unité.
                    .onChange(of: unit) { old, new in
                        guard let old, let new, old != new else { return }
                        field.follow(from: old, to: new, current: currentText)
                    }
                    .onChange(of: value) { _, _ in
                        // Ne pas écraser ce que l'utilisateur est en train de taper.
                        if !isFocused { field.show(currentText) }
                    }
                    .frame(width: fieldWidth)

                if let suffix {
                    Text(verbatim: suffix)
                        .foregroundStyle(Theme.label2)
                }
            }

            if rejected, rejection == nil {
                Text(Self.boundsHint(range: range, format: format))
                    .font(Theme.Font.footnote)
                    .foregroundStyle(SettingsWarningStyle())
                    .fixedSize(horizontal: fieldWidth != nil, vertical: true)
            }
        }
    }

    /// Le gris du système ne ferait que 3,4 à 4:1 dans le creux des Réglages sous la Feutrine.
    private var prompt: Text? {
        guard let placeholder else { return nil }
        #if os(iOS)
        if hasFeltSettings { return Text(verbatim: placeholder).foregroundStyle(Color(FeltPalette.of(scheme).ink2)) }
        #endif
        return Text(verbatim: placeholder)
    }

    @ViewBuilder
    private var styledField: some View {
        let input = TextField("", text: $field.text, prompt: prompt)
            #if os(iOS)
            .keyboardType(.decimalPad)
            #endif
        if isBordered {
            #if os(iOS)
            input.modifier(SettingsField(isFocused: isFocused))
            #else
            input.textFieldStyle(.roundedBorder)
            #endif
        } else {
            let well = RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous)
            input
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

    private func setRejected(_ value: Bool) {
        rejected = value
        rejection?.wrappedValue = value
    }

    private func commit() {
        switch field.entry(current: currentText, range: range, unit: unit, clearable: onClear != nil) {
        case .unchanged:
            setRejected(false)
            field.show(currentText)
        case .cleared:
            setRejected(false)
            field.show("")
            onClear?()
        case .refused:
            setRejected(!field.text.trimmingCharacters(in: .whitespaces).isEmpty)
            field.show(currentText)
        case .value(let value):
            setRejected(false)
            onCommit(value)
            field.show(format(value))
        }
    }
}

#if os(iOS)
/// Le champ à bordure du système ; dans les Réglages sous la Feutrine, un creux de sa palette :
/// celui du système y serait noir la nuit, blanc le jour.
private struct SettingsField: ViewModifier {
    let isFocused: Bool
    @Environment(\.hasFeltSettings) private var hasFeltSettings
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if hasFeltSettings {
            let palette = FeltPalette.of(scheme), well = RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous)
            content
                .textFieldStyle(.plain)
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .background(well.fill(Color(palette.well)))
                .overlay(well.strokeBorder(Color(isFocused ? palette.accent : palette.hairline), lineWidth: isFocused ? 2 : 1))
        } else {
            content.textFieldStyle(.roundedBorder)
        }
    }
}
#endif
