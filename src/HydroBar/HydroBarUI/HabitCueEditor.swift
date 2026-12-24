//
//  HabitCueEditor.swift
//  HydroBar
//
//  L'éditeur du déclic (spec Coach § A3), en feuille sur l'iPhone : la phrase
//  qui se construit, onze moments, et l'heure proposée pour chacun. Le Mac
//  a son propre écran (`HabitCueEditorMac`) ; la logique est dans
//  `HabitCueDraft`, les textes dans `HabitCueEditorText`.
//

#if os(iOS)
import SwiftUI

struct HabitCueEditor: View {
    @ObservedObject var manager: HydrationManager
    @State var draft: HabitCueDraft
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isWriting: Bool

    private var cue: HabitCue? { draft.cue(now: manager.displayedNow, calendar: .current) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    sentence
                    moments
                    if draft.moment == .custom { words }
                    time
                    if draft.original != nil { removeButton }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(Text(verbatim: HabitCueEditorText.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", comment: "Cancel button")) { dismiss() }
                        .feltText(\.ink)
                }
                ToolbarItem(placement: .principal) {
                    Text(verbatim: HabitCueEditorText.title)
                        .font(BrandFonts.display(18, relativeTo: .headline))
                        .foregroundStyle(Theme.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Save", comment: "Save the leave period")) {
                        manager.setHabitCue(cue)
                        dismiss()
                    }
                    .disabled(cue == nil)
                    .feltText(cue == nil ? \.skyInk2 : \.ink)
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground { ThemedWallpaper(style: manager.effectiveWallpaper) }
        .themedColorScheme()
    }

    /// La phrase telle qu'elle s'affichera.
    private var sentence: some View {
        Text(verbatim: HabitCueEditorText.sentence(draft))
            .font(BrandFonts.display(26, weight: .bold, relativeTo: .title2))
            .foregroundStyle(Brand.labelOnDark)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
    }

    private var moments: some View {
        ChipFlowLayout(spacing: 8) {
            ForEach(HabitCue.Moment.allCases, id: \.self) { moment in
                chip(moment)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(.card)
    }

    private func chip(_ moment: HabitCue.Moment) -> some View {
        let isChosen = draft.moment == moment
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return Button {
            draft.choose(moment)
            isWriting = moment == .custom
        } label: {
            HStack(spacing: 7) {
                Image(systemName: HabitCueEditorText.symbol(moment))
                    .font(.system(.footnote, weight: .semibold))
                    .foregroundStyle(isChosen ? Brand.labelOnAction : Brand.waterLight)
                    .accessibilityHidden(true)
                Text(verbatim: CoachText.momentName(moment))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(isChosen ? Brand.labelOnAction : Brand.labelOnDark)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background {
                if isChosen {
                    PieceFill(shape, Brand.action, felt: FeltFill(.rounded(22), \.action, lift: .badge))
                } else {
                    PieceFill(shape, Brand.inset, felt: FeltFill(.rounded(22), \.key, lift: .badge))
                }
            }
            .overlay { GlassRim(shape, isChosen ? Color.clear : Brand.keyRim) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var field: RoundedRectangle { RoundedRectangle(cornerRadius: 12, style: .continuous) }

    /// Le texte libre d'« Autre », à la suite de « Quand… ».
    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: HabitCueEditorText.when)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityHidden(true)
            TextField(text: $draft.text) { Text(verbatim: HabitCueEditorText.example) }
            .font(BrandFonts.text(17, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            // La suite de « Quand… » : pas de majuscule.
            .textInputAutocapitalization(.never)
            .submitLabel(.done)
            .focused($isWriting)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background { PieceFill(field, Brand.inset, felt: FeltFill(.rounded(12), \.rail, lift: .badge)) }
            .overlay { GlassRim(field, Brand.keyRim) }
            .accessibilityLabel(Text(verbatim: HabitCueEditorText.when))
            .onChange(of: draft.text) { draft.limitText() }
            footnote(HabitCueEditorText.wordsNote(draft))
        }
        .panel()
    }

    private var time: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    timeLabel.fixedSize()
                    Spacer(minLength: 8)
                    timePicker
                }
                VStack(alignment: .leading, spacing: 8) {
                    timeLabel
                    timePicker
                }
            }
            footnote(HabitCueEditorText.timeNote)
        }
        .panel()
    }

    private var timeLabel: some View {
        Text(verbatim: HabitCueEditorText.timeLabel)
            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .accessibilityHidden(true)
    }

    private var timePicker: some View {
        DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
            Text(verbatim: HabitCueEditorText.timeLabel)
        }
        .labelsHidden()
        .frame(minHeight: 44)
    }

    private var timeBinding: Binding<Date> {
        Binding { draft.clockTime(calendar: .current) } set: { draft.setClockTime($0, calendar: .current) }
    }

    private func footnote(_ text: String) -> some View {
        Text(verbatim: text)
            .font(BrandFonts.text(13, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Sans rouge ni confirmation : rien d'autre ne se perd, et le choix se refait.
    private var removeButton: some View {
        Button {
            manager.setHabitCue(nil)
            dismiss()
        } label: {
            Text(verbatim: HabitCueEditorText.remove)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

private extension View {
    func panel() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface(.card)
    }
}
#endif
