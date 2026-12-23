//
//  TodayView.swift
//  HydroBariOS
//
//  L'écran Aujourd'hui dans le monde du site (spec § 4.1, direction A) : le
//  fond d'écran derrière tout, deux boutons ronds en verre et le titre en
//  haut, puis une seule vitre sombre jusqu'en bas. Dans la vitre, l'anneau
//  d'eau et sa légende, puis les blocs dans l'ordre de `TodayLayout`
//  (boissons du jour, pastille du défi, plaque de bonus, journal), réglés
//  dans le mode Modifier (spec Personnalisation § 4). Une seule plaque
//  ponctuelle à la fois (spec Boissons sous l'anneau § 4). En bas, à portée
//  du pouce, les touches et « Maintenir pour ajouter ». Réglages et journal
//  complet s'ouvrent en feuilles ; Statistiques fait glisser le pager vers
//  le tableau de bord.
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
    enum InitialSheet { case none, log, settings, streak }

    @ObservedObject var manager: HydrationManager
    let initialSheet: InitialSheet
    /// Page des Réglages à pousser à l'ouverture (debug `-HBScreen appearance|support`).
    let settingsDestination: SettingsDestination?
    /// Vrai quand l'accueil (fullScreenCover de RootView) couvre l'écran :
    /// gyroscope coupé et fête retenue, comme sous une feuille.
    let isCovered: Bool
    /// Bouton Statistiques : fait glisser le pager vers le tableau de bord.
    let onShowDashboard: () -> Void
    @State var showsSettings = false
    @State var showsLog = false
    /// Le verre « Cul sec ! » (spec Sensations § 6.1).
    @State private var showsGlass = false
    /// Page demandée par « Découvrir » ; effacée à la fermeture des Réglages.
    @State var pendingSettingsDestination: SettingsDestination?
    @EnvironmentObject var support: SupportStore
    @AppStorage(SupportNudge.shownKey) var supportNudgeShown = false
    @State var showsStreak = false
    @State var challengeSheet: ChallengeSheet? = .atLaunch
    @ObservedObject var milestones: MilestoneTracker
    /// La carte de jalon à l'écran : `RootView` la dessine au-dessus du pager.
    @Binding var presentedMilestone: Milestone?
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
    @StateObject private var celebrator = GoalCelebrator()
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject var bonusCenter: GoalBonusCenter
    /// La plaque « Annuler » après un ajout fait ici (spec Personnalisation § 7).
    @StateObject var addUndo = TodayAddUndo()
    /// Ordre et visibilité des blocs : réglage local à l'iPhone.
    @AppStorage(TodayLayout.key) private var layoutRaw = ""
    /// Le mode Modifier (spec Personnalisation § 4).
    @State private var isEditing = false
    /// La touche dont l'éditeur est ouvert (mode Modifier).
    @State private var editedKey: EditedKey?
    /// Le défilement de la vitre : garde le bas visible quand la plaque
    /// « Annuler » prend sa place (spec Correctifs perso § 5).
    @State var paneScroll = ScrollPosition(edge: .top)
    /// La plaque ponctuelle montrée : une seule à la fois, les autres
    /// attendent (spec Boissons sous l'anneau § 4).
    @State var shownPlate: TodayPlate?
    /// La fenêtre qui suit un retour sur l'écran : la priorité des plaques
    /// s'applique à chaque changement (`returnedToToday`).
    @State var awaitingFreshPlate = false
    @State var plateWindowTask: Task<Void, Never>?
    @State var plateWindow = TodayPlateWindow()
    /// Vrai après un passage en arrière-plan, jusqu'au retour au premier plan.
    @State var wasBackgrounded = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    init(manager: HydrationManager, initialSheet: InitialSheet = .none,
         settingsDestination: SettingsDestination? = nil, isCovered: Bool = false,
         presentedMilestone: Binding<Milestone?> = .constant(nil),
         onShowDashboard: @escaping () -> Void = {}) {
        self.manager = manager
        self.milestones = manager.milestones
        self.initialSheet = initialSheet
        self.settingsDestination = settingsDestination
        self.isCovered = isCovered
        _presentedMilestone = presentedMilestone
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
        GoalReach.isReached(amountMl: manager.currentMl, goalMl: manager.targetMl)
    }

    /// Ce qui cache l'écran Aujourd'hui. Une feuille ajoutée plus bas s'ajoute ici.
    private var covers: Set<TodayCover> {
        let states: [TodayCover: Bool] = [
            .outside: isCovered, .settings: showsSettings, .log: showsLog, .streak: showsStreak,
            .glass: showsGlass, .keyEditor: editedKey != nil, .challenge: challengeSheet != nil
        ]
        return Set(states.filter(\.value).keys)
    }

    var isHidden: Bool { !covers.isEmpty }

    /// La disposition enregistrée, lue de façon tolérante (défaut si illisible).
    var currentLayout: TodayLayout {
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
        .modifier(ReviewPromptTrigger(celebration: shownBurstID, isCalm: isCalm, manager: manager))
        .modifier(tipsHost(celebration: shownBurstID))
        .modifier(MilestonePresenter(manager: manager, milestones: milestones,
                                     presented: $presentedMilestone, covers: covers))
        // La double tape du défi, après le médaillon s'il y en a un.
        .modifier(ChallengeDayHaptic(manager: manager, milestones: milestones, isHidden: isHidden))
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
        }
        .onChange(of: celebrator.burstID) { playPendingBurst(after: 0) }
        // Après une feuille, on attend la fin de sa descente.
        .onChange(of: isHidden) {
            playPendingBurst(after: 0.35)
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            // Au retour, la priorité des plaques ponctuelles reprend.
            if isHidden { addUndo.withdraw() } else { returnedToToday() }
        }
        // Quitter l'écran (tableau de bord, accueil) ferme le mode Modifier.
        .onChange(of: isCovered) { if isCovered { isEditing = false } }
        .coordinateSpace(.named("today"))
        .sheet(isPresented: $showsSettings, onDismiss: { pendingSettingsDestination = nil }) {
            SettingsSheet(manager: manager, initialDestination: pendingSettingsDestination ?? settingsDestination)
        }
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        .sheet(isPresented: $showsStreak) { StreakSheet(manager: manager) }
        .fullScreenCover(isPresented: $showsGlass) { DrinkingGlassView(manager: manager) }
        .sheet(item: $challengeSheet) { sheet in
            switch sheet {
            case .detail: ChallengeDetailSheet(manager: manager)
            case .chooser: ChallengeChooserSheet(manager: manager)
            }
        }
        .sheet(item: $editedKey) { PresetKeyEditor(manager: manager, index: $0.index) }
        .task { openInitialSheet() }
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
                        if showsNoteInScroll { safetyNotePlate }
                        ring
                        caption
                        GoalBonusMention(manager: manager)
                        if isEditing {
                            TodayEditPanel(manager: manager)
                        } else {
                            tipSlot(isCalm: isCalm)
                            let layout = currentLayout
                            ForEach(layout.order, id: \.self) { block in
                                blockView(block, layout: layout)
                            }
                            // Les bannières ponctuelles restent hors de l'édition, en fin de
                            // vitre ; une seule plaque à la fois (spec Boissons sous l'anneau § 4).
                            invitationPlates
                            if showsPresetSuggestionPlate {
                                PresetSuggestionPlate(manager: manager)
                                    .simultaneousGesture(TapGesture().onEnded { closePlateWindow() })
                            }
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

            if !showsNoteInScroll { safetyNotePlate.padding(.horizontal, 16).padding(.bottom, 8) }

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
        .cardSurface(.card, tint: isGoalReached ? .goal : .neutral)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: isGoalReached)
        .environment(\.colorScheme, .dark)
        .task { bonusCenter.update() }
        // « Retirer » (ici ou sur le Mac) ferme les propositions du jour.
        .onChange(of: manager.todayGoalBonusMl) { _, _ in bonusCenter.update() }
        // Une seule plaque ponctuelle à la fois ; au retour au premier plan,
        // la priorité reprend (spec Boissons sous l'anneau § 4).
        // Le premier calcul (ouverture) ne s'anime pas ; la fenêtre de retour
        // se ferme à la première interaction (une prise) ou en quittant l'écran.
        .onChange(of: plateCandidates, initial: true) { old, new in updateShownPlate(animated: old != new) }
        // Une note de sécurité à l'écran les fait attendre (spec Cartes en feutrine § 2.5).
        .onChange(of: manager.safetyNote) { old, new in safetyNoteChanged(from: old, to: new) }
        .onChange(of: scenePhase) { scenePhaseChanged(scenePhase) }
        .onChange(of: addUndo.event?.id) { closePlateWindow() }
        .onChange(of: bonusCenter.isRefreshing) { bonusRefreshChanged(bonusCenter.isRefreshing) }
        .onAppear { openPlateWindow() }
        .onDisappear { closePlateWindow() }
    }

    /// Un bloc de la vitre. L'état du jour (type de journée, gourde) suit
    /// toujours le journal, qui garde sa ligne même masqué.
    @ViewBuilder
    private func blockView(_ block: TodayBlock, layout: TodayLayout) -> some View {
        switch block {
        case .drinks: drinksRow(layout: layout)
        case .streak: streakChip(layout: layout)
        case .challenge:
            if layout.isVisible(.challenge) {
                ChallengeCard(manager: manager) { challengeSheet = $0 }
                    .equatable()
            }
        case .bonus:
            if layout.isVisible(.bonus), shownPlate == .goalBonus, let proposal = bonusCenter.proposal {
                GoalBonusPlate(item: proposal, format: manager.displayValue(for:),
                               onAdd: { closePlateWindow(); bonusCenter.accept(proposal) },
                               onDismiss: { closePlateWindow(); bonusCenter.dismiss(proposal) })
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

    /// « Modifier Aujourd'hui », en bas de la vitre.
    private var editButton: some View {
        Button { setEditing(true) } label: {
            Label(String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode"),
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
            if manager.isLogReadOnly { ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable) }
            keyRow
            if currentLayout.isVisible(.holdButton) {
                HoldToAddButton(manager: manager,
                                onHoldChange: { isHolding = $0 },
                                onAdded: { didAdd($0) })
                    // Plafonnée : au-delà, la touche mangerait la moitié de l'écran.
                    // Pas de loupe d'accessibilité : elle s'ouvre par un appui long,
                    // le geste même qui verse ici.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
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

    // MARK: - Actions

    /// Entre dans le mode Modifier ou en sort ; la plaque « Annuler » s'en va.
    private func setEditing(_ editing: Bool) {
        addUndo.withdraw()
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { isEditing = editing }
        // Un bloc de bonus remontré pendant l'édition retrouve sa priorité.
        if !editing { updateShownPlate(fresh: true) }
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

    /// Un ajout fait ici : la plaque « Annuler », le versement haptique et le compte des astuces.
    private func didAdd(_ event: IntakeEvent) {
        addUndo.offer(event, manager: manager)
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
        TipLedger.noteInAppAdd()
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

    private func openInitialSheet() {
        guard !didOpenInitialSheet else { return }
        didOpenInitialSheet = true
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "HBMilestone"), let milestone = Milestone(rawValue: raw) {
            milestones.force(milestone)
        }
        #endif
        switch initialSheet {
        case .none: break
        case .log: showsLog = true
        case .settings: showsSettings = true
        case .streak: showsStreak = true
        }
    }
}

/// Boîte de référence : la modifier n'invalide pas la vue qui la garde.
private final class PointBox {
    var value: CGPoint = .zero
}

private extension TodayView {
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

    /// La plaque de suggestion n'est dessinée que hors du mode Modifier ; la touche visée la suit.
    var showsPresetSuggestionPlate: Bool { shownPlate == .presetSuggestion && !isEditing }

    /// Rien n'est ouvert ni en cours : la demande d'avis peut passer (spec 2026-12-17 § 3).
    var isCalm: Bool {
        !isHidden && !isHolding && !isEditing && addUndo.event == nil && scenePhase == .active
            && presentedMilestone == nil
    }

    /// Les touches, sur une ou deux rangées. En mode Modifier, toucher une
    /// touche ouvre son éditeur (jamais d'ajout, y compris par VoiceOver) ;
    /// « + » en ajoute une. Quand la suggestion de touche est à l'écran, la
    /// touche qu'elle remplacerait est mise en évidence.
    var keyRow: some View {
        PresetKeyRows(manager: manager, isEditing: isEditing,
                      highlightedIndex: showsPresetSuggestionPlate ? manager.presetSuggestion?.replacingIndex : nil,
                      onAdded: { didAdd($0) },
                      onEdit: { editedKey = EditedKey(index: $0) },
                      onAdd: { launchDrop(from: $0) })
    }
}
