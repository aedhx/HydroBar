//
//  HabitCueEditorMac.swift
//  HydroBar
//
//  L'éditeur du déclic sur Mac (spec Coach § A3) : à la place du contenu du
//  popover, jamais dans une fenêtre ni une feuille. Un menu pour les onze
//  moments. Entrée enregistre, Échap annule. La saisie vit dans le popover
//  (`HabitCueEditing`) : le fermer ne la perd pas.
//

#if os(macOS)
import SwiftUI

struct HabitCueEditorMac: View {
    @ObservedObject var manager: HydrationManager
    @Binding var draft: HabitCueDraft
    /// Annulé, enregistré ou retiré.
    let onClose: () -> Void
    @FocusState private var isWriting: Bool
    @Environment(\.isFelt) private var isFelt

    private var cue: HabitCue? { draft.cue(now: manager.displayedNow, calendar: .current) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: HabitCueEditorText.title)
                    .font(Theme.Font.calloutMedium)
                    .foregroundStyle(Theme.note)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: HabitCueEditorText.sentence(draft))
                    .font(.system(size: 17, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            momentMenu
            if draft.moment == .custom { words }
            time
            if draft.original != nil { removeButton }
            buttons
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Le champ de texte garde Échap pour lui : le bouton Annuler ne le verrait pas.
        .onExitCommand(perform: onClose)
    }

    /// Le menu du système ; sous la Feutrine, le même choix derrière une pièce.
    @ViewBuilder private var momentMenu: some View {
        if isFelt {
            Menu {
                momentPicker.pickerStyle(.inline)
            } label: {
                // Un seul texte : le menu fait un bouton de chacune des vues de son étiquette.
                Text(Image(systemName: HabitCueEditorText.symbol(draft.moment)))
                    + Text(verbatim: "  \(CoachText.momentName(draft.moment))  ")
                    + Text(Image(systemName: "chevron.up.chevron.down"))
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .fixedSize()
            // Celle du menu du système, quelle que soit l'icône.
            .frame(height: 24)
            .accessibilityLabel(Text(verbatim: CoachText.chooseMoment))
            .accessibilityValue(Text(verbatim: CoachText.momentName(draft.moment)))
        } else {
            momentPicker.pickerStyle(.menu)
        }
    }

    private var momentPicker: some View {
        Picker(selection: Binding { draft.moment } set: { moment in
            draft.choose(moment)
            isWriting = moment == .custom
        }) {
            ForEach(HabitCue.Moment.allCases, id: \.self) { moment in
                Label(CoachText.momentName(moment), systemImage: HabitCueEditorText.symbol(moment)).tag(moment)
            }
        } label: {
            Text(verbatim: CoachText.chooseMoment)
        }
        .labelsHidden()
    }

    /// Le texte libre d'« Autre », à la suite de « Quand… ».
    private var words: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: HabitCueEditorText.when)
                .font(Theme.Font.callout)
                .accessibilityHidden(true)
            TextField(text: $draft.text, prompt: Text(verbatim: HabitCueEditorText.example)) {
                Text(verbatim: HabitCueEditorText.when)
            }
            .labelsHidden()
            .popoverField()
            .focused($isWriting)
            .onSubmit(save)
            .onChange(of: draft.text) { draft.limitText() }
            note(HabitCueEditorText.wordsNote(draft))
        }
    }

    private var time: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: HabitCueEditorText.timeLabel)
                    .font(Theme.Font.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                DatePicker(selection: Binding { draft.clockTime(calendar: .current) } set: { draft.setClockTime($0, calendar: .current) },
                           displayedComponents: .hourAndMinute) {
                    Text(verbatim: HabitCueEditorText.timeLabel)
                }
                .datePickerStyle(.stepperField)
                .popoverDateField()
                .labelsHidden()
                .fixedSize()
                // Le bouton + / − dépasse de son cadre : il reste dans la marge.
                .padding(.trailing, 4)
            }
            note(HabitCueEditorText.timeNote)
        }
    }

    private func note(_ text: String) -> some View {
        Text(verbatim: text)
            .font(Theme.Font.caption)
            .foregroundStyle(Theme.note)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Sans rouge ni confirmation : rien d'autre ne se perd, et le choix se refait.
    private var removeButton: some View {
        Button {
            manager.setHabitCue(nil)
            onClose()
        } label: {
            Text(verbatim: HabitCueEditorText.remove)
                .font(Theme.Font.callout)
                .foregroundStyle(Theme.note)
                .contentShape(Rectangle())
        }
        .popoverPlainButton()
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            Spacer(minLength: 0)
            Button(String(localized: "Cancel", comment: "Cancel button"), action: onClose)
                .popoverButton()
                .keyboardShortcut(.cancelAction)
            Button(String(localized: "Save", comment: "Save the leave period"), action: save)
                .popoverButton(isMain: true)
                .keyboardShortcut(.defaultAction)
                .disabled(cue == nil)
        }
    }

    private func save() {
        guard let cue else { return }
        manager.setHabitCue(cue)
        onClose()
    }
}

extension Binding where Value == HabitCueEditing {
    /// La saisie en cours, pour l'éditeur ouvert à cet endroit.
    @MainActor
    func draft(in place: HabitCueEditing.Place) -> Binding<HabitCueDraft>? {
        guard wrappedValue.isOpen(in: place), let draft = wrappedValue.draft else { return nil }
        return Binding<HabitCueDraft> { wrappedValue.draft ?? draft } set: { wrappedValue.update($0) }
    }
}
#endif
