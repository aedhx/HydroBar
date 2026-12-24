//
//  TodayView+Pane.swift
//  HydroBariOS
//
//  La plaque « Annuler » et la vitre d'Aujourd'hui (spec Correctifs perso § 5),
//  une seule plaque ponctuelle à la fois (spec Boissons sous l'anneau § 4), à
//  part pour garder `TodayView` sous la limite de longueur du lint.
//

import SwiftUI

/// La plaque « Annuler » et la vitre (spec Correctifs perso § 5), à part pour
/// garder le corps de `TodayView` sous la limite de longueur du lint.
extension TodayView {
    var isHidden: Bool { !covers.isEmpty }

    /// La disposition enregistrée, lue de façon tolérante (défaut si illisible).
    var currentLayout: TodayLayout {
        TodayLayout.decode(layoutRaw)
    }

    var isGoalReached: Bool {
        GoalReach.isReached(amountMl: manager.currentMl, goalMl: manager.targetMl)
    }

    /// Un ajout fait ici : la plaque « Annuler », le versement haptique et le compte des astuces.
    func didAdd(_ event: IntakeEvent) {
        addUndo.offer(event, manager: manager)
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
        TipLedger.noteInAppAdd()
    }

    /// Courbe commune de la plaque « Annuler », de son emplacement et du
    /// défilement compensé (celle d'`AddUndoPlate`).
    static var plateCurve: Animation { Brand.uiCurve(0.3) }

    /// La plaque vient de prendre sa place : la zone qui défile a rétréci par
    /// le bas. Si l'on était au bout du défilement, le contenu remonte
    /// d'autant (et de la ligne de journal qui apparaît avec la prise, le cas
    /// échéant : l'ancien contenu juge « au bout », le nouveau donne la fin),
    /// pour que la dernière ligne visible reste entière. Quand la plaque
    /// s'en va, il redescend si besoin.
    func keepBottomVisible(old: PaneGeometry, new: PaneGeometry) {
        // La plaque s'en va : la zone grandit ; si le contenu était remonté
        // au-delà de la nouvelle fin, il redescend avec elle.
        if addUndo.event == nil, new.viewport > old.viewport,
           let end = PaneScroll.offsetClampedToEnd(offset: new.offset, viewport: new.viewport, contentHeight: new.content) {
            withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: end) }
            return
        }
        // Tant que la note de sécurité est en haut de la vitre (tailles
        // d'accessibilité), c'est elle qu'on montre, pas la fin.
        guard addUndo.event != nil, !showsNoteInScroll,
              let target = PaneScroll.offsetKeepingBottom(offset: old.offset, oldViewport: old.viewport,
                                                          newViewport: new.viewport, oldContentHeight: old.content,
                                                          contentHeight: new.content)
        else { return }
        withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: target) }
    }

    /// La ligne « Boissons du jour », seulement les jours où une autre boisson
    /// que l'eau a été bue (spec Boissons sous l'anneau § 2). Après un ajout
    /// fait ici, elle apparaît sur la courbe de la plaque « Annuler »
    /// (`plateCurve`, posée sur la vitre ; rien avec « Réduire les animations »).
    @ViewBuilder
    func drinksRow(layout: TodayLayout) -> some View {
        let parts = TodayDrinks.parts(of: manager.todayEvents)
        if layout.isVisible(.drinks), !parts.isEmpty {
            TodayDrinksRow(parts: parts, unit: manager.selectedUnit, customDrinks: manager.customDrinks) {
                showsLog = true
            }
            .equatable()
            .transition(.opacity)
        }
    }

    /// Type de journée et gourde : hors édition, juste avant le journal.
    @ViewBuilder
    var dayState: some View {
        if manager.dayPlan.enabled {
            DayKindChip(manager: manager)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .cardSurface(.pill)
        }
        if manager.bottleModeEnabled {
            BottleView(manager: manager)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .panelPiece()
        }
    }

    /// Le centre de la pastille ✓ : sur la ligne médiane de l'arc, à 45° du
    /// haut vers la droite (vers 1 h 30), d'après la géométrie de
    /// WaterRingView pour un anneau de ce cadre.
    static func badgeCenter(in size: CGSize) -> CGPoint {
        let radius = WaterRingView.arcRadius(forDiameter: min(size.width, size.height))
        let angle = Double.pi / 4
        return CGPoint(x: size.width / 2 + radius * CGFloat(sin(angle)),
                       y: size.height / 2 - radius * CGFloat(cos(angle)))
    }

    /// La pastille ✓ posée sur l'arc, en haut à droite, à l'objectif atteint.
    var goalBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Brand.labelOnGoal)
            .frame(width: 30, height: 30)
            .background { PieceFill(Circle(), Brand.goal, felt: FeltFill(.capsule, \.goal, lift: .piece)) }
            .accessibilityHidden(true)
            .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Une plaque à la fois (spec Boissons sous l'anneau § 4)

    /// Les plaques ponctuelles qui attendent leur tour. Un bloc « Plaques de
    /// bonus » masqué ne propose rien : il ne retient pas la suggestion.
    var plateCandidates: Set<TodayPlate> {
        var candidates: Set<TodayPlate> = []
        if currentLayout.isVisible(.bonus), bonusCenter.proposal != nil { candidates.insert(.goalBonus) }
        if showsReasonPrompt { candidates.insert(.usageReason) }
        if let suggestion = manager.presetSuggestion,
           manager.quickPresets.indices.contains(suggestion.replacingIndex) {
            candidates.insert(.presetSuggestion)
        }
        if showsSupportNudge { candidates.insert(.supportNudge) }
        return coach.candidates(among: candidates)
    }

    /// Choisit la plaque montrée. Sans `fresh`, celle à l'écran garde sa place
    /// tant qu'elle attend encore ; `fresh` (retour au premier plan, feuille
    /// refermée, sortie du mode Modifier) ou la fenêtre de retour ouverte
    /// (`awaitingFreshPlate`) réapplique la priorité. Même courbe que la plaque
    /// « Annuler », rien avec « Réduire les animations » ni au premier calcul
    /// (`animated: false` : les plaques ne glissent pas à chaque lancement).
    func updateShownPlate(fresh: Bool = false, animated: Bool = true) {
        let next = TodayPlates.shown(current: fresh ? nil : shownPlate, candidates: plateCandidates,
                                     awaitingFresh: awaitingFreshPlate,
                                     safetyNoteShown: safetyDisplay.shown != nil)
        guard next != shownPlate else { return }
        withAnimation(reduceMotion || !animated ? nil : Self.plateCurve) { shownPlate = next }
    }

    /// Un retour sur Aujourd'hui (ouverture, premier plan, feuille refermée) :
    /// la priorité reprend, et reste appliquée à chaque changement pendant
    /// quelques secondes, le temps que la proposition de bonus arrive de
    /// HealthKit et de la météo (spec Boissons sous l'anneau § 4).
    func returnedToToday() {
        openPlateWindow()
        coach.opened()
        refreshCoach()
        updateShownPlate(fresh: true)
    }

    /// Ouvre la fenêtre « plaque fraîche » ; elle se ferme à la fin de
    /// l'actualisation du bonus lancée par ce retour (`bonusRefreshChanged`),
    /// à la première interaction (`closePlateWindow`) ou au plafond de 10 s.
    func openPlateWindow() {
        plateWindowTask?.cancel()
        plateWindow = TodayPlateWindow()
        awaitingFreshPlate = true
        plateWindowTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(TodayPlateWindow.cap))
            guard !Task.isCancelled else { return }
            awaitingFreshPlate = false
        }
    }

    func closePlateWindow() {
        plateWindowTask?.cancel()
        plateWindowTask = nil
        awaitingFreshPlate = false
    }

    /// L'actualisation du bonus a démarré ou fini : à la fin, la fenêtre reste
    /// ouverte un court instant, le temps que la proposition arrive.
    func bonusRefreshChanged(_ isRefreshing: Bool) {
        guard awaitingFreshPlate, plateWindow.refreshChanged(isRefreshing: isRefreshing) else { return }
        plateWindowTask?.cancel()
        plateWindowTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(TodayPlateWindow.grace))
            guard !Task.isCancelled else { return }
            awaitingFreshPlate = false
        }
    }

    /// Le premier plan ne se reprend qu'après un vrai passage en arrière-plan :
    /// le Centre de contrôle ou de notifications (`.active` → `.inactive` →
    /// `.active`) ne change rien.
    func scenePhaseChanged(_ phase: ScenePhase) {
        if phase == .background {
            wasBackgrounded = true
        } else if phase == .active, wasBackgrounded {
            wasBackgrounded = false
            returnedToToday()
        }
    }

    #if DEBUG
    /// Debug : `-HBToday undolate` propose la plaque 2 s après le lancement,
    /// sur la dernière prise, pour voir le contenu remonter avec elle.
    func debugOfferUndoLater() async {
        await debugAcceptCoachLater()
        guard UserDefaults.standard.string(forKey: "HBToday") == "undolate",
              let event = manager.todayEvents.first else { return }
        try? await Task.sleep(for: .seconds(2))
        addUndo.offer(event, manager: manager)
    }
    #endif
}

/// Ce que la vitre lit de son défilement (spec Correctifs perso § 5).
struct PaneGeometry: Equatable {
    var offset: Double
    var viewport: Double
    var content: Double
}

/// Ce qui sort par le bas s'efface sur 14 pt au lieu d'être tranché net au ras
/// de la plaque ou des touches. Les 28 pt de marge basse gardent la fin du
/// contenu hors du fondu. Sous la Feutrine, le haut s'efface aussi : rien ne
/// passe sur la couture de la carte.
struct PaneFade: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        content.mask {
            VStack(spacing: 0) {
                if isFelt {
                    Color.clear.frame(height: 8)
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 14)
                }
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 14)
            }
        }
    }
}
