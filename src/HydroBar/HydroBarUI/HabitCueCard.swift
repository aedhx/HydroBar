//
//  HabitCueCard.swift
//  HydroBar
//
//  La carte « Vos habitudes » du tableau de bord (spec Coach § A3) : le
//  déclic en une phrase, son heure et les jours tenus. Jamais les jours
//  manqués : sans jour tenu, le compte ne s'affiche pas.
//

import Combine
import SwiftUI

/// Des valeurs, pas le manager, comme les autres cartes du tableau de bord.
struct HabitCueCard: View {
    struct Status: Equatable {
        var cue: HabitCue?
        /// Choisi avec une version plus récente (`hasUnreadableHabitCue`).
        var isUnreadable = false
        var progress = HabitCue.Progress(kept: 0, of: 0)
        var startsTomorrow = false
    }

    let status: Status
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: sentence)
                    .font(status.cue == nil ? secondaryFont : sentenceFont)
                    .foregroundStyle(status.cue == nil ? secondaryColor : primaryColor)
                if let detail {
                    Text(verbatim: detail)
                        .font(secondaryFont)
                        .monospacedDigit()
                        .foregroundStyle(secondaryColor)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            editButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sentence: String {
        if let cue = status.cue { return CoachText.cueSentence(cue) }
        return status.isUnreadable
            ? String(localized: "This moment was chosen with a newer version of HydroBar. Update HydroBar here to see it.",
                     comment: "Habits card: the synced habit cue can't be read by this version")
            : String(localized: "A glass of water, tied to a moment of your day.", comment: "Habits card: no habit cue yet")
    }

    /// « Vers 08:00 · 4 jours sur 5 ». Un « Autre » sans son texte a déjà dit l'heure.
    private var detail: String? {
        guard let cue = status.cue else { return nil }
        var parts: [String] = []
        if cue.moment != .custom || cue.text != nil {
            parts.append(String(format: String(localized: "Around %@", comment: "Habits card: time of the habit cue; %@ is a time of day"),
                                CoachText.clock(cue.minuteOfDay)))
        }
        if status.startsTomorrow {
            parts.append(ChallengeText.startsTomorrow)
        } else if status.progress.kept > 0 {
            parts.append(CoachText.cueProgress(status.progress))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var editButton: some View {
        Button(action: onEdit) {
            Text(verbatim: status.cue == nil
                 ? CoachText.chooseMoment
                 : String(localized: "habit.edit", defaultValue: "Edit", comment: "Habits card: button that opens the habit cue editor (a verb)"))
                #if os(iOS)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Capsule())
                #endif
        }
        #if os(iOS)
        .buttonStyle(PressableStyle())
        #endif
    }

    private var sentenceFont: Font {
        #if os(iOS)
        BrandFonts.text(17, weight: .semibold, relativeTo: .body)
        #else
        Theme.Font.bodyMedium
        #endif
    }

    private var primaryColor: Color {
        #if os(iOS)
        Brand.labelOnDark
        #else
        .primary
        #endif
    }

    private var secondaryColor: Color {
        #if os(iOS)
        Brand.labelOnDark2
        #else
        .secondary
        #endif
    }

    private var secondaryFont: Font {
        #if os(iOS)
        StatsFont.callout
        #else
        Theme.Font.callout
        #endif
    }
}

/// La section du tableau de bord. L'éditeur s'ouvre en feuille sur l'iPhone,
/// à la place des statistiques sur Mac.
struct HabitsSection: View {
    @ObservedObject var manager: HydrationManager
    #if os(macOS)
    let onEdit: (HabitCueDraft) -> Void
    #else
    @State private var draft: HabitCueDraft?
    #endif
    @State private var status = HabitCueCard.Status()

    /// Ce qui change l'affichage, hors journal. Le compte lit tout le journal :
    /// il se fait dans `refresh`, pas à chaque publication du manager.
    private struct Trigger: Equatable {
        let raw: String
        let text: String?
        let minute: Int
    }

    private var trigger: Trigger {
        Trigger(raw: manager.habitCueRaw, text: UserDefaults.standard.string(forKey: HabitCue.textKey),
                minute: Int(manager.displayedNow.timeIntervalSinceReferenceDate / 60))
    }

    var body: some View {
        StatsSection(Text("Your Habits", comment: "Dashboard card title: the habit cue")) {
            HabitCueCard(status: status) {
                #if os(macOS)
                onEdit(manager.habitCueDraft())
                #else
                draft = manager.habitCueDraft()
                #endif
            }
        }
        .onChange(of: trigger, initial: true) { refresh() }
        .onReceive(manager.$log.dropFirst().receive(on: RunLoop.main)) { _ in refresh() }
        #if os(iOS)
        .sheet(item: $draft) { HabitCueEditor(manager: manager, draft: $0) }
        #endif
    }

    private func refresh() {
        let now = manager.displayedNow, calendar = Calendar.current
        var next = HabitCueCard.Status(cue: manager.habitCue, isUnreadable: manager.hasUnreadableHabitCue)
        if let cue = next.cue {
            next.progress = cue.progress(now: now, events: manager.log.events, calendar: calendar)
            next.startsTomorrow = cue.startDay > DayKey.string(for: now, calendar: calendar)
        }
        if next != status { status = next }
    }
}
