//
//  TodayView.swift
//  HydroBariOS
//
//  L'écran Aujourd'hui dans le monde du site (spec § 4.1, direction A) : le
//  fond d'écran derrière tout, deux boutons ronds en verre et le titre en
//  haut, puis une seule vitre sombre jusqu'en bas. Dans la vitre, l'anneau
//  d'eau et sa légende, puis les blocs dans l'ordre de `TodayLayout`
//  (pastille du défi, plaque de bonus, journal), réglés dans le mode
//  Modifier (spec Personnalisation § 4) ; en bas, à portée du pouce, les
//  touches et « Maintenir pour ajouter ». Réglages et journal complet
//  s'ouvrent en feuilles ; Statistiques fait glisser le pager vers le
//  tableau de bord.
//
//  Le mode Modifier s'ouvre par « Modifier Aujourd'hui » en bas de la vitre,
//  jamais par un appui long (réservé au menu des boissons d'une touche), et
//  se ferme par « Terminé » ou en quittant l'écran. Un appui long sur l'anneau
//  ouvre le verre caché « Cul sec ! » (spec Sensations § 6.1).
//

import SwiftUI

struct TodayView: View {
    /// Feuille à ouvrir au premier affichage : sert à l'argument de lancement
    /// Debug `-HBScreen` (captures de recette), `.none` sinon.
    enum InitialSheet { case none, log, settings }

    @ObservedObject var manager: HydrationManager
    let initialSheet: InitialSheet
    /// Vrai quand l'accueil (fullScreenCover de RootView) couvre l'écran :
    /// gyroscope coupé et fête retenue, comme sous une feuille.
    let isCovered: Bool
    /// Bouton Statistiques : fait glisser le pager vers le tableau de bord.
    let onShowDashboard: () -> Void
    @State private var showsSettings = false
    @State private var showsLog = false
    /// Le verre « Cul sec ! » (spec Sensations § 6.1).
    @State private var showsGlass = false
    @State private var didOpenInitialSheet = false
    /// Vrai pendant « Maintenir pour ajouter » : des bulles montent dans l'eau.
    @State private var isHolding = false
    @State private var drops: [DropEffect.Drop] = []
    /// Centre de l'anneau dans l'espace "today", là où tombent les gouttes.
    /// Gardé dans une boîte non observée : il change à chaque image de
    /// défilement, et ne se lit qu'au départ d'une goutte ou d'une gerbe.
    @State private var ringCenter = PointBox()
    /// La fête affichée : elle rattrape `celebrator.burstID` quand plus rien
    /// ne couvre l'écran, pour ne pas jouer cachée derrière une feuille.
    @State private var shownBurstID = 0
    /// Le jour du défi était déjà réussi : la double tape ne se joue qu'au passage.
    @State private var challengeDoneToday = false
    @StateObject private var celebrator = GoalCelebrator()
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject private var bonusCenter: GoalBonusCenter
    /// La plaque « Annuler » après un ajout fait ici (spec Personnalisation § 7).
    @StateObject private var addUndo = TodayAddUndo()
    /// Ordre et visibilité des blocs : réglage local à l'iPhone.
    @AppStorage(TodayLayout.key) private var layoutRaw = ""
    /// Le mode Modifier (spec Personnalisation § 4).
    @State private var isEditing = false
    /// La touche dont l'éditeur est ouvert (mode Modifier).
    @State private var editedKey: EditedKey?
    /// Le défilement de la vitre : garde le bas visible quand la plaque
    /// « Annuler » prend sa place (spec Correctifs perso § 5).
    @State private var paneScroll = ScrollPosition(edge: .top)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(manager: HydrationManager, initialSheet: InitialSheet = .none, isCovered: Bool = false,
         onShowDashboard: @escaping () -> Void = {}) {
        self.manager = manager
        self.initialSheet = initialSheet
        self.isCovered = isCovered
        self.onShowDashboard = onShowDashboard
        _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
        #if DEBUG
        // Captures de recette : `-HBToday undo` montre la plaque « Annuler »
        // sur la dernière prise du jour ; `-HBToday edit` ouvre le mode Modifier ;
        // `-HBToday undolate` la propose 2 s après le lancement.
        let debug = UserDefaults.standard.string(forKey: "HBToday")
        if debug == "undo" {
            _addUndo = StateObject(wrappedValue: TodayAddUndo(event: manager.todayEvents.first))
        }
        _isEditing = State(initialValue: debug == "edit" || debug == "editkey")
        // `-HBGlass on` ouvre le verre « Cul sec ! » au lancement.
        _showsGlass = State(initialValue: UserDefaults.standard.string(forKey: "HBGlass") == "on")
        // `-HBToday editkey` ouvre aussi l'éditeur de la première touche.
        if debug == "editkey" { _editedKey = State(initialValue: EditedKey(index: 0)) }
        #endif
    }

    private var isGoalReached: Bool {
        manager.targetMl > 0 && manager.currentMl >= manager.targetMl
    }

    /// Une feuille, l'accueil ou la page du tableau de bord cache l'écran Aujourd'hui.
    private var isHidden: Bool {
        isCovered || showsSettings || showsLog || showsGlass
    }

    /// La disposition enregistrée, lue de façon tolérante (défaut si illisible).
    private var currentLayout: TodayLayout {
        TodayLayout.decode(layoutRaw)
    }

    var body: some View {
        VStack(spacing: 14) {
            header
            pane
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .overlay { DropEffect(drops: drops) }
        .overlay {
            // La gerbe part du centre de l'anneau.
            CelebrationBurst(trigger: shownBurstID)
                .frame(width: 900, height: 900)
                .position(ringCenter.value)
        }
        // La fête se sent : montée puis trois tapes (spec Sensations § 5.3).
        .onChange(of: shownBurstID) { HapticsService.shared.play(HapticPatterns.goalReached) }
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
            noteChallengeDay()
        }
        .onChange(of: celebrator.burstID) { playPendingBurst(after: 0) }
        // Après une feuille, on attend la fin de sa descente.
        .onChange(of: isHidden) {
            playPendingBurst(after: 0.35)
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            if isHidden { addUndo.withdraw() }
        }
        // Quitter l'écran (tableau de bord, accueil) ferme le mode Modifier.
        .onChange(of: isCovered) { if isCovered { isEditing = false } }
        .coordinateSpace(.named("today"))
        .sheet(isPresented: $showsSettings) { SettingsSheet(manager: manager) }
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        .fullScreenCover(isPresented: $showsGlass) { DrinkingGlassView(manager: manager) }
        .sheet(item: $editedKey) { PresetKeyEditor(manager: manager, index: $0.index) }
        .task { openInitialSheet() }
        .task { challengeDoneToday = Challenge.isTodayDone(manager.challengeProgress()) }
        #if DEBUG
        .task { await debugOfferUndoLater() }
        #endif
    }

    // MARK: - En haut

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            if isEditing {
                // Garde le titre au centre : la place du bouton Statistiques.
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            } else {
                GlassIconButton(systemImage: "chart.bar.fill",
                                label: String(localized: "Statistics", comment: "Title for statistics view")) {
                    onShowDashboard()
                }
            }
            Spacer(minLength: 0)
            VStack(spacing: 1) {
                Group {
                    if isEditing {
                        // Un seul mot, à toutes les tailles ; la date reste dessous
                        // (spec Correctifs perso § 3). La clé « Edit » existe déjà
                        // pour le menu Mac (« Édition ») : clé propre ici.
                        Text(verbatim: String(localized: "today.editTitle", defaultValue: "Edit",
                                              comment: "Title of Today in edit mode: one short word, the date is shown below"))
                    } else {
                        Text("Today", comment: "Title for today's view")
                    }
                }
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(2)
            }
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            // Plafonné : aux plus grandes tailles, l'en-tête mangerait la
            // hauteur de l'anneau et du journal (qui, eux, défilent).
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .layoutPriority(1)
            Spacer(minLength: 0)
            if isEditing {
                // Le bouton garde sa taille : c'est le titre qui rend la place.
                EditDoneButton { setEditing(false) }
                    .fixedSize()
                    .layoutPriority(2)
            } else {
                GlassIconButton(systemImage: "gearshape.fill",
                                label: String(localized: "Settings", comment: "Title for settings view")) {
                    showsSettings = true
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: - La vitre

    private var pane: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 18) {
                        ring
                        caption
                        GoalBonusMention(manager: manager)
                        if isEditing {
                            TodayEditPanel(manager: manager)
                        } else {
                            let layout = currentLayout
                            ForEach(layout.order, id: \.self) { block in
                                blockView(block, layout: layout)
                            }
                            // Les bannières ponctuelles restent hors de l'édition, en fin de vitre.
                            PresetSuggestionBanner(manager: manager)
                            editButton
                        }
                        Color.clear.frame(height: 0).id(Self.endAnchor)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    // Assez de marge pour que « Journal du jour (n) » finisse
                    // entièrement au-dessus de la barre de touches.
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                .scrollPosition($paneScroll)
                .onScrollGeometryChange(for: PaneGeometry.self) { geometry in
                    PaneGeometry(offset: geometry.contentOffset.y,
                                 viewport: geometry.containerSize.height,
                                 content: geometry.contentSize.height)
                } action: { old, new in
                    keepBottomVisible(old: old, new: new)
                }
                // Ce qui sort par le bas s'efface sur 14 pt au lieu d'être
                // tranché net au ras de la plaque ou des touches. Les 28 pt de
                // marge basse gardent la fin du contenu hors du fondu.
                .mask {
                    VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 14)
                    }
                }
                #if DEBUG
                .task { await debugScroll(reader) }
                #endif
            }

            // « +20 cl · Annuler » après un ajout fait ici : la plaque a sa
            // propre place entre le défilement et les touches. La zone qui
            // défile rétrécit d'autant ; le contenu remonte avec elle pour
            // que la dernière ligne visible le reste (`keepBottomVisible`).
            AddUndoPlate(undo: addUndo, manager: manager)
                .padding(.vertical, addUndo.event == nil ? 0 : 6)

            controls
        }
        // L'emplacement de la plaque s'ouvre et se referme avec elle, sur la
        // même courbe (instantané avec « Réduire les animations »).
        .animation(reduceMotion ? nil : Self.plateCurve, value: addUndo.event?.id)
        .frame(maxHeight: .infinity)
        .glassPane(isGoalReached ? .goal : .dark)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: isGoalReached)
        .environment(\.colorScheme, .dark)
        .task { bonusCenter.update() }
        // « Retirer » (ici ou sur le Mac) ferme les propositions du jour.
        .onChange(of: manager.todayGoalBonusMl) { _, _ in bonusCenter.update() }
    }

    /// Un bloc de la vitre. L'état du jour (type de journée, gourde) suit
    /// toujours le journal, qui garde sa ligne même masqué.
    @ViewBuilder
    private func blockView(_ block: TodayBlock, layout: TodayLayout) -> some View {
        switch block {
        case .challenge:
            if layout.isVisible(.challenge) {
                ChallengeCard(manager: manager)
                    .equatable()
            }
        case .bonus:
            if layout.isVisible(.bonus), let proposal = bonusCenter.proposal {
                GoalBonusPlate(item: proposal, format: manager.displayValue(for:),
                               onAdd: { bonusCenter.accept(proposal) },
                               onDismiss: { bonusCenter.dismiss(proposal) })
            }
        case .log:
            dayState
            TodayLogPreview(manager: manager, showsRows: layout.isVisible(.log)) { showsLog = true }
                .id(Self.logAnchor)
        case .holdButton:
            // Sous les touches, dans `controls`.
            EmptyView()
        }
    }

    /// Type de journée et gourde : hors édition, juste avant le journal.
    @ViewBuilder
    private var dayState: some View {
        if manager.dayPlan.enabled {
            DayKindChip(manager: manager)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.keyRim, lineWidth: 1))
        }
        if manager.bottleModeEnabled {
            BottleView(manager: manager)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Brand.inset))
        }
    }

    /// « Modifier Aujourd'hui », en bas de la vitre.
    private var editButton: some View {
        Button { setEditing(true) } label: {
            Label(String(localized: "Edit Today", comment: "Title of Today in edit mode, and the button that opens it"),
                  systemImage: "slider.horizontal.3")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }

    private var ring: some View {
        LiveWaterRing(manager: manager,
                      isGoalReached: isGoalReached,
                      bubbles: isHolding,
                      isActive: !isHidden)
            .aspectRatio(1, contentMode: .fit)
            // 75 % de la largeur ; un peu moins aux tailles d'accessibilité,
            // pour laisser la légende et le journal remonter.
            .containerRelativeFrame(.horizontal) { width, _ in
                width * (dynamicTypeSize.isAccessibilitySize ? 0.6 : 0.75)
            }
            .onGeometryChange(for: CGPoint.self) { proxy in
                let frame = proxy.frame(in: .named("today"))
                return CGPoint(x: frame.midX, y: frame.midY)
            } action: { ringCenter.value = $0 }
            .overlay {
                GeometryReader { proxy in
                    if isGoalReached {
                        goalBadge.position(Self.badgeCenter(in: proxy.size))
                    }
                }
            }
            .animation(reduceMotion ? nil : Brand.springy, value: isGoalReached)
            // Caché : un appui long ouvre le verre « Cul sec ! ». Jamais en
            // mode Modifier (spec Sensations § 6.1).
            .onLongPressGesture(minimumDuration: 0.6) {
                guard !isEditing else { return }
                HapticsService.shared.play(HapticPatterns.ringLongPress)
                showsGlass = true
            }
    }

    /// Le centre de la pastille ✓ : sur la ligne médiane de l'arc, à 45° du
    /// haut vers la droite (vers 1 h 30), d'après la géométrie de
    /// WaterRingView pour un anneau de ce cadre.
    private static func badgeCenter(in size: CGSize) -> CGPoint {
        let radius = WaterRingView.arcRadius(forDiameter: min(size.width, size.height))
        let angle = Double.pi / 4
        return CGPoint(x: size.width / 2 + radius * CGFloat(sin(angle)),
                       y: size.height / 2 - radius * CGFloat(cos(angle)))
    }

    /// La pastille ✓ posée sur l'arc, en haut à droite, à l'objectif atteint.
    private var goalBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Brand.goal))
            .accessibilityHidden(true)
            .transition(.scale.combined(with: .opacity))
    }

    /// Quantité sur objectif et allure, avec les clés et formats de la
    /// légende de ProgressRingView (« %@ / %@ », « On track », « %@ behind »).
    /// Côte à côte, ou l'une sous l'autre si Dynamic Type les élargit.
    private var caption: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                amountCaption
                if manager.expectedProgress != nil {
                    Circle().fill(Brand.labelOnDark2.opacity(0.5)).frame(width: 3, height: 3)
                    paceCaption
                }
            }
            VStack(spacing: 4) {
                amountCaption
                if manager.expectedProgress != nil { paceCaption }
            }
        }
        .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark2)
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .padding(.top, -2)
    }

    private var amountCaption: some View {
        Text("\(manager.displayValue(for: manager.currentMl)) / \(manager.displayValue(for: manager.targetMl))")
            .contentTransition(.numericText(value: manager.currentMl))
            // La quantité défile vraiment ; coupé avec Réduire les animations.
            .animation(reduceMotion ? nil : Brand.uiCurve(0.4), value: manager.currentMl)
    }

    @ViewBuilder
    private var paceCaption: some View {
        if let deficit = manager.paceDeficitMl {
            Text(String(format: String(localized: "%@ behind",
                                       comment: "Pace caption when the user is behind schedule"),
                        manager.displayValue(for: manager.selectedUnit.roundedForPaceDeficit(ml: deficit))))
                .foregroundStyle(Theme.warning)
        } else {
            Text("On track", comment: "Pace caption when the user is on schedule")
        }
    }

    // MARK: - En bas, sous le pouce

    private var controls: some View {
        VStack(spacing: 12) {
            if manager.isLogReadOnly { ReadOnlyNotice() }
            keyRow
            if currentLayout.isVisible(.holdButton) {
                HoldToAddButton(manager: manager,
                                onHoldChange: { isHolding = $0 },
                                onAdded: { didAdd($0) })
                    // En mode Modifier, le bouton se montre sans agir.
                    .allowsHitTesting(!isEditing)
                    .opacity(isEditing ? 0.45 : 1)
                    .accessibilityHidden(isEditing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .overlay(alignment: .top) {
            Rectangle().fill(Brand.hairline).frame(height: 1)
        }
    }

    /// Les touches, sur une ou deux rangées. En mode Modifier, toucher une
    /// touche ouvre son éditeur (jamais d'ajout, y compris par VoiceOver) ;
    /// « + » en ajoute une.
    private var keyRow: some View {
        PresetKeyRows(manager: manager, isEditing: isEditing,
                      onAdded: { didAdd($0) },
                      onEdit: { editedKey = EditedKey(index: $0) },
                      onAdd: { launchDrop(from: $0) })
    }

    // MARK: - Actions

    /// Entre dans le mode Modifier ou en sort ; la plaque « Annuler » s'en va.
    private func setEditing(_ editing: Bool) {
        addUndo.withdraw()
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { isEditing = editing }
    }

    /// Une goutte de la touche vers l'anneau, retirée une fois tombée.
    private func launchDrop(from origin: CGPoint) {
        guard ringCenter.value != .zero else { return }
        let drop = DropEffect.Drop(id: UUID(), from: origin, to: ringCenter.value)
        drops.append(drop)
        DispatchQueue.main.asyncAfter(deadline: .now() + DropEffect.lifetime) {
            drops.removeAll { $0.id == drop.id }
        }
    }

    /// Un ajout fait ici : la plaque « Annuler » et le versement haptique.
    private func didAdd(_ event: IntakeEvent) {
        addUndo.offer(event, manager: manager)
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
    }

    /// Le jour du défi vient d'être réussi pendant que l'écran est visible :
    /// la double tape, après le versement.
    private func noteChallengeDay() {
        let done = Challenge.isTodayDone(manager.challengeProgress())
        defer { challengeDoneToday = done }
        guard done, !challengeDoneToday, !isHidden else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            HapticsService.shared.play(HapticPatterns.challengeDay)
        }
    }

    /// Joue une fois la fête en attente, l'écran découvert. Le jour est déjà
    /// marqué par GoalCelebrator : seul l'affichage (et l'haptique) est
    /// différé, et plusieurs fêtes retenues n'en font qu'une.
    private func playPendingBurst(after delay: TimeInterval) {
        guard !isHidden, shownBurstID != celebrator.burstID else { return }
        guard delay > 0 else {
            shownBurstID = celebrator.burstID
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !isHidden else { return }
            shownBurstID = celebrator.burstID
        }
    }

    /// Identifiant de l'aperçu du journal dans le défilement de la vitre.
    private static let logAnchor = "todayLog"
    /// Fin du défilement de la vitre (capture de recette `-HBTodayAnchor end`).
    private static let endAnchor = "todayEnd"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log` fait défiler la vitre jusqu'à l'aperçu
    /// du journal (captures de recette). La pastille du défi, sous
    /// l'anneau, n'a plus besoin de défilement.
    private func debugScroll(_ reader: ScrollViewProxy) async {
        let anchor = UserDefaults.standard.string(forKey: "HBTodayAnchor")
        guard anchor == "log" || anchor == "end" else { return }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(anchor == "end" ? Self.endAnchor : Self.logAnchor, anchor: .bottom)
    }
    #endif

    private func openInitialSheet() {
        guard !didOpenInitialSheet else { return }
        didOpenInitialSheet = true
        switch initialSheet {
        case .none: break
        case .log: showsLog = true
        case .settings: showsSettings = true
        }
    }
}

/// La plaque « Annuler » et la vitre (spec Correctifs perso § 5), à part pour
/// garder le corps de `TodayView` sous la limite de longueur du lint.
private extension TodayView {
    /// Courbe commune de la plaque « Annuler », de son emplacement et du
    /// défilement compensé (celle d'`AddUndoPlate`).
    static var plateCurve: Animation { Brand.uiCurve(0.3) }

    /// La plaque vient de prendre sa place : la zone qui défile a rétréci par
    /// le bas. Le contenu remonte d'autant, pour que la dernière ligne
    /// visible reste entière. Quand elle s'en va, il redescend si besoin.
    func keepBottomVisible(old: PaneGeometry, new: PaneGeometry) {
        // La plaque s'en va : la zone grandit ; si le contenu était remonté
        // au-delà de la nouvelle fin, il redescend avec elle.
        if addUndo.event == nil, new.viewport > old.viewport,
           let end = PaneScroll.offsetClampedToEnd(offset: new.offset, viewport: new.viewport, contentHeight: new.content) {
            withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: end) }
            return
        }
        guard addUndo.event != nil, abs(old.content - new.content) < 0.5,
              let target = PaneScroll.offsetKeepingBottom(offset: old.offset, oldViewport: old.viewport,
                                                          newViewport: new.viewport, contentHeight: new.content)
        else { return }
        withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: target) }
    }

    #if DEBUG
    /// Debug : `-HBToday undolate` propose la plaque 2 s après le lancement,
    /// sur la dernière prise, pour voir le contenu remonter avec elle.
    func debugOfferUndoLater() async {
        guard UserDefaults.standard.string(forKey: "HBToday") == "undolate",
              let event = manager.todayEvents.first else { return }
        try? await Task.sleep(for: .seconds(2))
        addUndo.offer(event, manager: manager)
    }
    #endif
}

/// Boîte de référence : la modifier n'invalide pas la vue qui la garde.
private final class PointBox {
    var value: CGPoint = .zero
}

/// Ce que la vitre lit de son défilement (spec Correctifs perso § 5).
private struct PaneGeometry: Equatable {
    var offset: Double
    var viewport: Double
    var content: Double
}
