//
//  MainView.swift
//  HydroBar
// 
//  Created by Antoine DX on 13/01/2026.
//

import SwiftUI
import AppKit

struct MainView: View {
    @ObservedObject private var manager = HydrationManager.shared
    @ObservedObject private var navigation = AppNavigation.shared
    @State private var currentView: ViewType = .main
    /// La plaque du moment : gardée ici, elle survit au passage par les statistiques.
    @State private var plates = PopoverPlateState()
    /// L'éditeur du déclic, à la place d'Aujourd'hui ou des statistiques.
    @State private var cue = HabitCueEditing()
    @AppStorage(TodayLogView.expandedKey) private var isLogExpanded = false

    /// La hauteur libre sous l'en-tête : le bas d'Aujourd'hui reste accessible.
    private var maxContentHeight: CGFloat {
        PopoverHeight.content(screen: navigation.popoverScreenHeight ?? NSScreen.main?.visibleFrame.height ?? 800)
    }

    private var isTodayShown: Bool { currentView != .statistics && !cue.isOpen(in: .today) }
    
    var body: some View {
        VStack(spacing: 0) {
            PopoverHeader(title: titleForCurrentView, isStatistics: currentView == .statistics) {
                currentView = currentView == .statistics ? .main : .statistics
            }

            // Corps - Affichage conditionnel selon la vue
            Group {
                switch currentView {
                case .main, .settings:
                    // Les réglages ont leur fenêtre : le popover n'affiche
                    // jamais `.settings`.
                    if let draft = $cue.draft(in: .today) {
                        HabitCueEditorMac(manager: manager, draft: draft, onClose: finishCue)
                            .padding(Theme.Spacing.inset)
                            .modifier(PopoverCard())
                    } else {
                        MainContentView(manager: manager, plates: $plates, maxHeight: maxContentHeight,
                                        onEditCue: { cue.open($0, in: .today, fromOffer: true) },
                                        openStatistics: { currentView = .statistics })
                    }
                case .statistics:
                    // Défilante : avec la vue sur l'année et le bilan du mois, les
                    // statistiques dépassent la hauteur maximale du popover.
                    StatisticsScrollView(manager: manager, cue: $cue, onFinishCue: finishCue)
                        .frame(maxHeight: 620)
                }
            }
            // Hauteur idéale = hauteur du contenu : le popover s'y ajuste seul
            // (sizingOptions dans l'AppDelegate).
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 320)
        .modifier(PopoverGround())
        .modifier(CardStyleRoot())
        .onChange(of: navigation.pendingRequest) { _, request in
            // Vue demandée par un deep link `hydrobar://open/...`.
            if let request, request.view != .settings { currentView = request.view }
        }
        .background(PopoverPlateClock(manager: manager, isLogOpen: isLogExpanded && isTodayShown, plates: $plates).equatable())
        .onDisappear {
            cue.popoverClosed(at: Date())
            FeltPopoverKeeper.shared.closed()
        }
        .onAppear {
            FeltPopoverKeeper.shared.opened()
            // Une saisie trop ancienne s'efface : le popover s'ouvre sur l'anneau.
            if cue.popoverOpened(at: Date(), isAllowed: manager.showsHabits, calendar: .current) { currentView = .main }
            // Une semaine finie entre dans l'historique à l'ouverture du popover.
            manager.recordFinishedChallenge()
        }
    }

    /// L'éditeur se ferme : ouvert depuis « En faire une habitude ? », il y a répondu.
    private func finishCue() {
        if cue.isFromOffer { plates.closeCueOffer() }
        cue.finish()
    }
    
    private var titleForCurrentView: String {
        switch currentView {
        case .main:
            return String(localized: "Today", comment: "Title for today's view")
        case .statistics:
            return String(localized: "Statistics", comment: "Title for statistics view")
        case .settings:
            return String(localized: "Settings", comment: "Title for settings view")
        }
    }
}

// MARK: - MainContentView
struct MainContentView: View {
    @ObservedObject var manager: HydrationManager
    @Binding var plates: PopoverPlateState
    /// Au-delà, le journal raccourcit, puis tout défile (`PopoverHeight`).
    let maxHeight: CGFloat
    /// Ouvre l'éditeur du déclic à la place de ce contenu.
    let onEditCue: (HabitCueDraft) -> Void
    /// Bascule vers les statistiques (ligne de série).
    let openStatistics: () -> Void
    @State private var isHolding = false
    @State private var holdTimer: Timer?
    @State private var isConfirmingReset = false
    @State private var contentHeight: CGFloat = 0
    @State private var logListHeight: CGFloat = 0

    /// Libellé du bouton : son rôle au repos, le total ajouté pendant l'appui.
    private var holdButtonLabel: String {
        isHolding
            ? "+" + manager.displayValue(for: manager.holdTotalMl)
            : String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
    }

    /// Une zone défilante même quand tout tient : passer de l'une à l'autre
    /// couperait un ajout maintenu en cours. Elle ne fait alors rien.
    var body: some View {
        let fits = contentHeight <= maxHeight
        ScrollView {
            content
                .modifier(PopoverCard())
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { contentHeight = $0 }
        }
        .scrollDisabled(fits)
        .scrollClipDisabled(fits)
        .scrollIndicators(fits ? .hidden : .automatic)
        .frame(maxHeight: maxHeight)
    }

    private var content: some View {
        VStack(spacing: 24) {
            // Jauge circulaire
            ProgressRingView(manager: manager, theme: manager.effectiveRingTheme)
                .padding(.top, 20)

            // Bonus d'objectif accepté sur l'iPhone (synchronisé).
            GoalBonusMention(manager: manager)
                .padding(.top, -12)

            // Défi calme en cours, ou sa suggestion (spec Santé § 6.3).
            ChallengeCardMac(manager: manager)
                .equatable()

            // Type de journée, quand les jours off ont leurs propres réglages.
            if manager.dayPlan.enabled {
                DayKindChip(manager: manager)
                    .padding(.top, -12)
            }

            // Série calme : une ligne, un bandeau de jalon, la note de sécurité.
            StreakLine(manager: manager, openStatistics: openStatistics)
            if manager.showStreak {
                MilestoneBanner(milestones: manager.milestones)
                    .padding(.horizontal, 20)
            }
            SafetyLine(manager: manager)
                .padding(.horizontal, 20)
            
            // Mode gourde
            if manager.bottleModeEnabled {
                BottleView(manager: manager)
                    .padding(.horizontal, 20)
            }

            if manager.isLogReadOnly { ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable).padding(.horizontal, 20) }

            // Touches : de 3 à 6, sur une ou deux rangées (spec Personnalisation § 3.3).
            VStack(spacing: 12) {
                let presets = manager.quickPresets
                ForEach(QuickPresetLayout.rows(count: presets.count, maxPerRow: QuickPresetLayout.macMaxPerRow),
                        id: \.lowerBound) { row in
                    HStack(spacing: 12) {
                        ForEach(row, id: \.self) { index in
                            presetButton(presets[index])
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            
            // Bouton Hold-to-Add
            ThemedHoldButton(
                label: holdButtonLabel,
                isHolding: isHolding,
                // Plein à 750 ml : la taille d'une grande bouteille.
                fillFraction: CGFloat(min(manager.holdTotalMl / 750, 1)),
                onPress: { if !isHolding { startHolding() } },
                onRelease: { stopHolding() }
            )
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .padding(.horizontal, 20)

            // Une plaque au plus, sous les boutons : aucun ne bouge sous le curseur.
            PopoverPlateSlot(manager: manager, plates: $plates, onEditCue: onEditCue)
                .padding(.horizontal, 20)

            // Journal du jour (F17)
            TodayLogView(manager: manager,
                         maxListHeight: PopoverHeight.logList(available: maxHeight, rest: contentHeight - logListHeight),
                         onListHeight: { logListHeight = $0 })
                .padding(.horizontal, 20)

            // Footer - Reset : la question se pose ici, jamais dans une fenêtre.
            resetFooter
                .padding(.vertical, 16)
        }
        .padding(.vertical, 16)
        .onDisappear {
            stopHolding()
            isConfirmingReset = false
        }
    }

    @ViewBuilder
    private var resetFooter: some View {
        if isConfirmingReset {
            // Les boutons sous la question : sur une seule ligne, elle serait
            // tronquée en français et en allemand (popover de 320 pt).
            VStack(spacing: 8) {
                Text("Reset today's intake?", comment: "Deep link confirmation title")
                    .foregroundStyle(Theme.note)
                HStack(spacing: 12) {
                    // Pas de raccourci Échap : rien ne garantit qu'il ne
                    // ferme pas aussi le popover (fermé, il oublie la question).
                    Button(String(localized: "Cancel", comment: "Cancel button")) { isConfirmingReset = false }
                        .popoverButton()
                    Button(String(localized: "Reset", comment: "Button: confirm removing today's drinks"), role: .destructive) {
                        isConfirmingReset = false
                        manager.resetDay()
                    }
                    .popoverButton()
                }
            }
            .font(Theme.Font.caption)
        } else {
            Button { isConfirmingReset = true } label: {
                Label(String(localized: "Reset my day", comment: "Button to reset daily progress"), systemImage: "arrow.counterclockwise")
                    .font(Theme.Font.caption)
                    .foregroundStyle(ThemedColor(.gray, \.ink2))
            }
            .popoverPlainButton()
            .disabled(manager.todayEvents.isEmpty)
        }
    }

    /// Une touche du popover : volume, et l'icône de la boisson hors eau.
    private func presetButton(_ preset: QuickPreset) -> some View {
        Button(action: {
            manager.add(preset)
        }) {
            HStack(spacing: 4) {
                if !preset.isWater {
                    DrinkIcon(drink: manager.drink(withID: preset.drinkID), textStyle: .callout)
                }
                Text(verbatim: manager.displayValue(for: preset.ml))
            }
                .font(Theme.Font.bodyMedium)
                .foregroundStyle(Theme.label)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .modifier(PresetSurface())
        }
        .popoverPlainButton(radius: FeltPopover.key)
        // « Ajouter 25 cl » plutôt que « 25 cl » seul.
        .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                   manager.presetTitle(preset)))
    }

    private func startHolding() {
        guard manager.beginHoldSession() else { return }
        isHolding = true
        // Une fois au début de l'appui, et non plus à chaque tick : rendre la
        // fenêtre active parcourait la liste des fenêtres 20 fois par seconde.
        NSApplication.shared.windows.first(where: { $0.isVisible })?.makeKey()

        holdTimer = Timer.scheduledTimer(withTimeInterval: HoldToAdd.tickInterval, repeats: true) { _ in
            guard isHolding else { return }
            let before = manager.holdTotalMl
            manager.addHeldWater(HoldToAdd.gulpMl)
            // Au plafond, plus rien ne coule : plus de retour haptique.
            guard manager.holdTotalMl > before else { return }
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        }
    }

    /// Une seule entrée d'annulation pour tout l'appui, une seule écriture :
    /// c'est `endHoldSession()` qui s'en charge. La vue modifiait auparavant la
    /// pile d'annulation du manager elle-même (cf. AUDIT § P1-3).
    private func stopHolding() {
        guard isHolding else { return }
        isHolding = false
        holdTimer?.invalidate()
        holdTimer = nil
        manager.endHoldSession()
    }
}

#Preview {
    MainView()
        .padding()
        .background(Color.black)
}
