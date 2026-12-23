//
//  HabitCueEditor.swift
//  HydroBar
//
//  L'éditeur du déclic (spec Coach § A3), en feuille sur l'iPhone : la phrase
//  qui se construit, onze moments, et l'heure proposée pour chacun. Le Mac
//  a son propre écran, dans le popover ; la logique est dans `HabitCueDraft`.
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
            .navigationTitle(Text(verbatim: Self.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    Text(verbatim: Self.title)
                        .font(BrandFonts.display(18, relativeTo: .headline))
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
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground { WallpaperView(style: manager.effectiveWallpaper) }
        .preferredColorScheme(.dark)
    }

    private static var title: String {
        String(localized: "Your Cue", comment: "Title of the habit cue editor: the moment that triggers a glass of water")
    }

    /// La phrase telle qu'elle s'affichera.
    private var sentence: some View {
        Text(verbatim: CoachText.cueSentence(HabitCue(moment: draft.moment, text: draft.text,
                                                      minuteOfDay: draft.minuteOfDay, startDay: "")))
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
                Image(systemName: Self.symbol(moment))
                    .font(.system(.footnote, weight: .semibold))
                    .foregroundStyle(isChosen ? Brand.labelOnDark : Brand.waterLight)
                    .accessibilityHidden(true)
                Text(verbatim: CoachText.momentName(moment))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(shape.fill(isChosen ? Brand.action : Brand.inset))
            .overlay(shape.strokeBorder(isChosen ? Color.clear : Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// Le texte libre d'« Autre », à la suite de « Quand… ».
    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("When…", comment: "Habit cue editor: label above the text field that completes “When …, I drink a glass of water.”")
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityHidden(true)
            TextField(text: $draft.text) {
                Text("I feed the cat", comment: "Habit cue editor: example in the text field; completes “When …, I drink a glass of water.”")
            }
            .font(BrandFonts.text(17, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            // La suite de « Quand… » : pas de majuscule.
            .textInputAutocapitalization(.never)
            .submitLabel(.done)
            .focused($isWriting)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.inset))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Brand.keyRim, lineWidth: 1))
            .accessibilityLabel(Text("When…", comment: "Habit cue editor: label above the text field that completes “When …, I drink a glass of water.”"))
            .onChange(of: draft.text) { _, text in
                if text.count > HabitCue.maxTextLength { draft.text = String(text.prefix(HabitCue.maxTextLength)) }
            }
            footnote(String(localized: "Your words stay on this device. Only the time syncs.",
                            comment: "Habit cue editor: under the free text field"))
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
            footnote(String(localized: "A drink logged within an hour of this time counts. No notification.",
                            comment: "Habit cue editor: under the time picker"))
        }
        .panel()
    }

    private var timeLabel: some View {
        Text("Around what time?", comment: "Habit cue editor: label of the time picker")
            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .accessibilityHidden(true)
    }

    private var timePicker: some View {
        DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
            Text("Around what time?", comment: "Habit cue editor: label of the time picker")
        }
        .labelsHidden()
        .frame(minHeight: 44)
    }

    /// Un jour fixe, sans changement d'heure : seule l'heure de l'horloge compte.
    private var timeBinding: Binding<Date> {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return Binding {
            calendar.date(bySettingHour: draft.minuteOfDay / 60, minute: draft.minuteOfDay % 60, second: 0, of: day) ?? day
        } set: { date in
            let clock = calendar.dateComponents([.hour, .minute], from: date)
            draft.minuteOfDay = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
        }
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
            Text("Remove This Moment", comment: "Habit cue editor: button that deletes the habit cue")
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    private static func symbol(_ moment: HabitCue.Moment) -> String {
        switch moment {
        case .wakeUp: "sunrise.fill"
        case .breakfast: "fork.knife"
        case .arriveWork: "briefcase.fill"
        case .afterLunch: "takeoutbag.and.cup.and.straw.fill"
        case .coffeeBreak: "cup.and.saucer.fill"
        case .beforeMeeting: "person.2.fill"
        case .backHome: "house.fill"
        case .dinner: "moon.fill"
        case .brushTeeth: "sparkles"
        case .afterSport: "figure.run"
        case .custom: "pencil"
        }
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
