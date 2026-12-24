//
//  StreakSheet.swift
//  HydroBariOS
//
//  Le détail de la série (spec § 7.2) : le chiffre, les 7 derniers jours,
//  record / total / grâce, l'explication, la pause et les médaillons.
//  Ni barre de progression ni compte à rebours vers le prochain jalon.
//

import SwiftUI

struct StreakSheet: View {
    @ObservedObject var manager: HydrationManager
    @ObservedObject private var milestones: MilestoneTracker
    @Environment(\.dismiss) private var dismiss
    @State private var showsPauseForm = StreakSheet.opensPauseForm
    /// Le jalon dont la carte est rouverte.
    @State private var reopened: Milestone?
    /// Le médaillon où VoiceOver revient, la carte fermée.
    @AccessibilityFocusState private var focusedMedal: Milestone?

    init(manager: HydrationManager) {
        self.manager = manager
        self.milestones = manager.milestones
    }

    private var status: StreakStatus { manager.streakStatus }

    /// Debug `-HBScreen pause` : la feuille s'ouvre sur la pause (captures).
    private static var opensPauseForm: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBScreen") == "pause"
        #else
        false
        #endif
    }

    // Le conteneur reprend celui de StatisticsSheet (NavigationStack, titre
    // central en Bricolage, Terminé, fond et apparence du thème).
    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Text("Streak", comment: "Streak title: section, sheet or KPI label"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("Streak", comment: "Streak title: section, sheet or KPI label")
                            .font(BrandFonts.display(18, relativeTo: .headline))
                            .foregroundStyle(Theme.label)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                            .feltText(\.ink)
                    }
                }
        }
        .accessibilityHidden(reopened != nil)
        .overlay {
            if let milestone = reopened {
                MilestoneOverlay(milestone: milestone, shares: manager.weekShares(),
                                 recall: manager.usageReason?.recall, celebrates: false) {
                    // Le focus attend que la carte, modale, ait quitté l'écran.
                    withAnimation(.easeOut(duration: 0.2), completionCriteria: .removed) {
                        reopened = nil
                    } completion: {
                        // Rouverte entre-temps : le focus reste à la carte.
                        if reopened == nil { focusedMedal = milestone }
                    }
                }
                .id(milestone)
                .transition(.opacity)
            }
        }
        // Carte ouverte, un balayage vers le bas ferme la carte (`MilestoneOverlay`), pas la feuille.
        .interactiveDismissDisabled(reopened != nil)
        .presentationDetents([.large])
        .presentationBackground { ThemedWallpaper(style: manager.effectiveWallpaper) }
        .themedColorScheme()
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 18) {
                hero
                week
                figures
                explanation
                pauseControl
                milestoneGrid
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .sheet(isPresented: $showsPauseForm) { PauseForm(manager: manager) }
    }

    private var hero: some View {
        VStack(spacing: 2) {
            Text(status.current, format: .number)
                .font(BrandFonts.display(64, weight: .heavy, relativeTo: .largeTitle))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .contentTransition(.numericText(value: Double(status.current)))
            Text("regular days", comment: "Caption under the big streak number")
                .font(BrandFonts.text(17, weight: .medium, relativeTo: .body))
                .foregroundStyle(Brand.labelOnSky2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var week: some View {
        HStack(spacing: 0) {
            ForEach(status.recentDays, id: \.dayKey) { day in
                VStack(spacing: 6) {
                    StreakDayDot(mark: day.mark)
                    Text(day.date.formatted(.dateTime.weekday(.narrow)))
                        .font(BrandFonts.text(12, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(Brand.labelOnDark2)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
                // Un seul élément par jour : « lundi, jour régulier ».
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: String(
                    localized: "\(day.date.formatted(.dateTime.weekday(.wide))), \(StreakDayDot(mark: day.mark).label)",
                    comment: "VoiceOver label of a day in the streak week: weekday, then its state")))
            }
        }
        .padding(.vertical, 14)
        .cardSurface(.card)
    }

    private var figures: some View {
        HStack(spacing: 10) {
            figure(String(localized: "Record", comment: "Statistics KPI: best streak"), "\(status.best)")
            figure(String(localized: "Total", comment: "Total regular days"), "\(status.totalRegularDays)")
            figure(String(localized: "Grace", comment: "Grace days in reserve"),
                   "\(status.graceBank)/\(StreakEngine.maxGrace)",
                   spoken: String(localized: "Grace days: \(status.graceBank) of \(StreakEngine.maxGrace)",
                                  comment: "Grace days left in reserve"))
        }
    }

    private func figure(_ title: String, _ value: String, spoken: String? = nil) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: value)
                .font(BrandFonts.display(24, weight: .bold, relativeTo: .title2))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
            Text(verbatim: title)
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .cardSurface(.plate)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(spoken ?? "\(title), \(value)")
    }

    /// Les règles, puis la phrase de rappel de la raison, s'il y en a une
    /// (spec onboarding-pourquoi § 5).
    private var explanation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A day counts once you reach half of your goal. If you miss one, a grace day covers it, without asking anything of you.",
                 comment: "Streak rules, short explanation")
                .font(BrandFonts.text(15, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnSky2)
            if let recall = manager.usageReason?.recall {
                Text(verbatim: recall)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var pauseControl: some View {
        if status.activePause != nil {
            Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                manager.resumeStreak()
            }
            .buttonStyle(PressableStyle())
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background { PieceFill(Capsule(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
        } else {
            Button(String(localized: "Pause streak…", comment: "Opens the streak pause form")) {
                showsPauseForm = true
            }
            .buttonStyle(PressableStyle())
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background { PieceFill(Capsule(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
        }
    }

    private var milestoneGrid: some View {
        let earned = milestones.celebrated.union(
            Milestones.reached(best: status.best,
                               hasClosedRing: Milestones.hasClosedRing(entries: manager.historyEntries,
                                                                       todayAmountMl: manager.currentMl,
                                                                       todayGoalMl: manager.targetMl)))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Milestones", comment: "Streak sheet section title")
                .font(BrandFonts.display(20, weight: .bold, relativeTo: .title3))
                .foregroundStyle(Brand.labelOnDark)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                ForEach(Milestone.allCases, id: \.self) { milestone in
                    medal(milestone, earned: earned.contains(milestone))
                }
            }
        }
        .padding(16)
        .cardSurface(.card)
    }

    /// Un médaillon acquis rouvre sa carte, avec Partager ; les autres sont inertes.
    @ViewBuilder
    private func medal(_ milestone: Milestone, earned: Bool) -> some View {
        if earned {
            Button { reopened = milestone } label: { MilestoneBadge(milestone: milestone, size: 56) }
                .buttonStyle(PressableStyle())
                .accessibilityFocused($focusedMedal, equals: milestone)
                .accessibilityHint(Text("Opens the card", comment: "VoiceOver hint of an earned milestone in the streak sheet"))
        } else {
            MilestoneBadge(milestone: milestone, earned: false, size: 56)
        }
    }
}

/// Une pastille des 7 derniers jours. Un jour manqué est un cercle gris,
/// jamais rouge.
struct StreakDayDot: View {
    let mark: DayMark
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        ZStack {
            switch mark {
            case .regular:
                Image(systemName: "drop.fill").foregroundStyle(Brand.waterLight)
            case .grace:
                Image(systemName: "drop.fill").foregroundStyle(Brand.labelOnDark2.opacity(0.7))
            case .paused:
                Capsule().fill(Brand.labelOnDark2.opacity(isFelt ? 0.75 : 0.6)).frame(width: 12, height: 3)
            case .missed:
                Circle().strokeBorder(Brand.labelOnDark.opacity(isFelt ? 0.55 : 0.25), lineWidth: 1.5).frame(width: 14, height: 14)
            case .inProgress:
                Image(systemName: "drop").foregroundStyle(Brand.waterLight)
            case .beforeStart:
                Circle().fill(Brand.labelOnDark.opacity(0.08)).frame(width: 6, height: 6)
            }
        }
        .font(.system(size: 16, weight: .semibold))
        .frame(width: 28, height: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
    }

    var label: String {
        switch mark {
        case .regular: return String(localized: "Regular day", comment: "VoiceOver day mark")
        case .grace: return String(localized: "Grace day", comment: "VoiceOver day mark")
        case .paused: return String(localized: "Paused", comment: "VoiceOver day mark")
        case .missed: return String(localized: "Missed", comment: "VoiceOver day mark")
        case .inProgress: return String(localized: "Today, in progress", comment: "VoiceOver day mark")
        case .beforeStart: return String(localized: "Not tracked yet", comment: "VoiceOver day mark")
        }
    }
}
