//
//  MainView.swift
//  HydroBar
// 
//  Created by Antoine DX on 13/01/2026.
//

import SwiftUI
import AppKit

// MARK: - HoldButton (NSViewRepresentable)
// Detects mouseDown/mouseUp directly — reliable in menu bar popovers
// where SwiftUI gestures can be swallowed by the window event chain.
struct HoldButton: NSViewRepresentable {
    var label: String
    var isHolding: Bool
    /// Niveau d'eau dans le bouton pendant l'appui, de 0 à 1.
    var fillFraction: CGFloat = 0
    var onPress: () -> Void
    var onRelease: () -> Void

    func makeNSView(context: Context) -> HoldButtonNSView {
        let view = HoldButtonNSView()
        view.label = label
        view.onPress = onPress
        view.onRelease = onRelease
        return view
    }

    func updateNSView(_ nsView: HoldButtonNSView, context: Context) {
        nsView.label = label
        nsView.onPress = onPress
        nsView.onRelease = onRelease
        nsView.isHolding = isHolding
        nsView.fillFraction = fillFraction
        nsView.needsDisplay = true
    }
}

class HoldButtonNSView: NSView {
    var label: String = ""
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?
    var isHolding: Bool = false
    var fillFraction: CGFloat = 0
    /// Numéro de l'appui en cours : l'arrêt différé de VoiceOver ne coupe que
    /// celui qui l'a lancé.
    private var session = 0

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        session += 1
        onPress?()
    }

    override func mouseUp(with event: NSEvent) {
        onRelease?()
    }

    // MARK: Accessibilité (F7)
    // Une NSView dessinée à la main est invisible pour VoiceOver. Elle se
    // présente comme un bouton ; un « appui » VoiceOver équivaut à maintenir
    // une seconde, un appui long n'ayant pas d'équivalent au clavier.

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { label }

    override func accessibilityPerformPress() -> Bool {
        session += 1
        let current = session
        onPress?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, self.session == current else { return }
            self.onRelease?()
        }
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.control, yRadius: Theme.Radius.control)
        Theme.NS.water.setFill()
        path.fill()

        // Pendant l'appui, le bouton se remplit comme un verre (v2) : on voit
        // combien on a versé, et quand relâcher.
        if isHolding, fillFraction > 0 {
            NSGraphicsContext.saveGraphicsState()
            path.addClip()
            let level = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height * min(fillFraction, 1))
            NSColor.systemCyan.withAlphaComponent(0.85).setFill()
            NSBezierPath(rect: level).fill()
            NSGraphicsContext.restoreGraphicsState()
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let size = (label as NSString).size(withAttributes: attrs)
        let rect = NSRect(
            x: (bounds.width - size.width) / 2,
            y: (bounds.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
        (label as NSString).draw(in: rect, withAttributes: attrs)
    }
}

struct MainView: View {
    @ObservedObject private var manager = HydrationManager.shared
    @ObservedObject private var navigation = AppNavigation.shared
    @State private var currentView: ViewType = .main
    /// La plaque du moment : gardée ici, elle survit au passage par les statistiques.
    @State private var plates = PopoverPlateState()
    /// L'éditeur du déclic, à la place d'Aujourd'hui ou des statistiques.
    @State private var cue = HabitCueEditing()
    /// « Demander » : la question ne vit qu'ici, le popover fermé l'oublie.
    @State private var asking = AssistantAsking()
    @AppStorage(TodayLogView.expandedKey) private var isLogExpanded = false

    /// La hauteur libre sous l'en-tête : le bas d'Aujourd'hui reste accessible.
    private var maxContentHeight: CGFloat {
        PopoverHeight.content(screen: navigation.popoverScreenHeight ?? NSScreen.main?.visibleFrame.height ?? 800)
    }

    private var isTodayShown: Bool { currentView != .statistics && !cue.isOpen(in: .today) }

    /// La plaque ne vient ni ne part au-dessus du journal ouvert, ni sous
    /// « Demander » : le popover changerait de taille.
    private var holdsPlates: Bool { asking.isOpen || (isLogExpanded && isTodayShown) }

    /// « Demander », ouvert des réglages, passe devant une saisie en cours. Elle
    /// revient ensuite, une fois lue la prise ajoutée et son « Annuler ».
    private var asksFirst: Bool { asking.isOpen || asking.undoable(logCount: manager.log.events.count) != nil }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header avec fond pour meilleure visibilité
            HStack {
                // Bouton Stats (gauche) - Toggle entre stats et main
                Button(action: {
                    if currentView == .statistics {
                        currentView = .main
                    } else {
                        currentView = .statistics
                    }
                }) {
                    Image(systemName: "chart.bar.fill")
                        .font(Theme.Font.control)
                        .foregroundColor(currentView == .statistics ? Theme.water : .secondary)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Statistics", comment: "Title for statistics view"))
                .accessibilityLabel(Text("Statistics", comment: "Title for statistics view"))
                .accessibilityAddTraits(currentView == .statistics ? .isSelected : [])
                
                Spacer()
                
                // Titre
                Text(titleForCurrentView)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Bouton Réglages (droite) : ouvre la fenêtre de réglages (v2).
                Button(action: { SettingsWindowController.shared.show() }) {
                    Image(systemName: "gearshape.fill")
                        .font(Theme.Font.control)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Settings", comment: "Title for settings view"))
                .accessibilityLabel(Text("Settings", comment: "Title for settings view"))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            
            Divider()

            // Corps - Affichage conditionnel selon la vue
            Group {
                switch currentView {
                case .main, .settings:
                    // Les réglages ont leur fenêtre : le popover n'affiche
                    // jamais `.settings`.
                    if !asksFirst, let draft = $cue.draft(in: .today) {
                        HabitCueEditorMac(manager: manager, draft: draft, onClose: finishCue)
                            .padding(Theme.Spacing.inset)
                    } else {
                        MainContentView(manager: manager, plates: $plates, asking: $asking, maxHeight: maxContentHeight,
                                        onEditCue: {
                                            asking.undone()
                                            cue.open($0, in: .today, fromOffer: true)
                                        },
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
        .background(.regularMaterial)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .modifier(CardStyleRoot())
        .onChange(of: navigation.pendingRequest) { _, request in
            // Vue demandée par un deep link `hydrobar://open/...`.
            if let request, request.view != .settings { currentView = request.view }
        }
        .onChange(of: navigation.isAskRequested) { openRequestedAsk() }
        .onChange(of: currentView) { if currentView != .main { asking.close() } }
        .onChange(of: asking.isOpen) { navigation.isAsking = asking.isOpen }
        .background(PopoverPlateClock(manager: manager, isLogOpen: holdsPlates, plates: $plates).equatable())
        .onDisappear {
            cue.popoverClosed(at: Date())
            asking.close()
            navigation.isAsking = false
            GestureTailMonitor.shared.stop()
        }
        .onAppear {
            // Une saisie trop ancienne s'efface : le popover s'ouvre sur l'anneau.
            if cue.popoverOpened(at: Date(), isAllowed: manager.showsHabits, calendar: .current) { currentView = .main }
            // Une semaine finie entre dans l'historique à l'ouverture du popover.
            manager.recordFinishedChallenge()
            openRequestedAsk()
        }
    }

    /// « Demander », en tête de « Comprendre » : le champ s'ouvre ici, jamais dans une fenêtre.
    private func openRequestedAsk() {
        guard navigation.isAskRequested else { return }
        navigation.isAskRequested = false
        currentView = .main
        asking.open()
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
    @Binding var asking: AssistantAsking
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
    /// Le bas de l'anneau : « Demander » commence dessous.
    @State private var ringHeight: CGFloat = 0
    private static let topID = "top"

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
        ScrollViewReader { reader in
            ScrollView {
                content
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { contentHeight = $0 }
                    .id(Self.topID)
            }
            .scrollDisabled(fits || asking.isOpen)
            .scrollClipDisabled(fits)
            .scrollIndicators(fits || asking.isOpen ? .hidden : .automatic)
            .onChange(of: asking.isOpen) { if asking.isOpen { reader.scrollTo(Self.topID, anchor: .top) } }
        }
        .frame(maxHeight: maxHeight)
        // Par-dessus, et non à la place : le popover garde sa hauteur au point près.
        .overlay(alignment: .top) {
            if asking.isOpen {
                AssistantPanelMac(manager: manager, asking: $asking)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .padding(.top, ringHeight)
                    .transition(.opacity)
            }
        }
    }

    private var content: some View {
        VStack(spacing: 24) {
            // Jauge circulaire
            ProgressRingView(manager: manager, theme: manager.effectiveRingTheme)
                .padding(.top, 20)
                // La marge du haut, l'anneau et l'écart qui le suit.
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height + 16 + 24 }) { ringHeight = $0 }

            // Sous « Demander », tout garde sa place, invisible et inerte :
            // ni clic, ni raccourci clavier.
            underTheRing
                .opacity(asking.isOpen ? 0 : 1)
                .disabled(asking.isOpen)
                .allowsHitTesting(!asking.isOpen)
                .accessibilityHidden(asking.isOpen)
        }
        .padding(.vertical, 16)
        .onChange(of: asking.isOpen) {
            stopHolding()
            // Restée ouverte, la question cacherait « Annuler ».
            isConfirmingReset = false
        }
        .onDisappear {
            stopHolding()
            isConfirmingReset = false
        }
    }

    private var underTheRing: some View {
        VStack(spacing: 24) {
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
            HoldButton(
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
                         onListHeight: { logListHeight = $0 },
                         onAsk: { asking.open() })
                .padding(.horizontal, 20)

            // Footer - Reset : la question se pose ici, jamais dans une fenêtre.
            resetFooter
                .padding(.vertical, 16)
        }
    }

    @ViewBuilder
    private var resetFooter: some View {
        if isConfirmingReset {
            // Les boutons sous la question : sur une seule ligne, elle serait
            // tronquée en français et en allemand (popover de 320 pt).
            VStack(spacing: 8) {
                Text("Reset today's intake?", comment: "Deep link confirmation title")
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    // Pas de raccourci Échap : rien ne garantit qu'il ne
                    // ferme pas aussi le popover (fermé, il oublie la question).
                    Button(String(localized: "Cancel", comment: "Cancel button")) { isConfirmingReset = false }
                    Button(String(localized: "Reset", comment: "Button: confirm removing today's drinks"), role: .destructive) {
                        isConfirmingReset = false
                        manager.resetDay()
                    }
                }
            }
            .font(Theme.Font.caption)
        } else if let event = asking.undoable(logCount: manager.log.events.count) {
            AssistantAddedLine(manager: manager, event: event) { asking.undone() }
        } else {
            Button { isConfirmingReset = true } label: {
                Label(String(localized: "Reset my day", comment: "Button to reset daily progress"), systemImage: "arrow.counterclockwise")
                    .font(Theme.Font.caption)
                    .foregroundColor(.gray)
            }
            .buttonStyle(.plain)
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
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .modifier(PresetSurface())
        }
        .buttonStyle(.plain)
        // « Ajouter 25 cl » plutôt que « 25 cl » seul.
        .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                   manager.presetTitle(preset)))
    }

    private func startHolding() {
        // Caché sous « Demander », le bouton ne verse rien, même à VoiceOver.
        guard !asking.isOpen, manager.beginHoldSession() else { return }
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
