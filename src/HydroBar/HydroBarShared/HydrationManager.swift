import Foundation
import SwiftUI
import Combine
import os

// `AppUnit` est défini dans AppGroupStore.swift, partagé avec le widget.

// MARK: - HydrationManager
class HydrationManager: ObservableObject {
    static let shared = HydrationManager()
    
    // MARK: - AppStorage Properties
    @AppStorage("targetMl") var storedTargetMl: Double = 2000.0
    @AppStorage("selectedUnit") var storedSelectedUnitRaw: String = AppUnit.cl.rawValue
    /// Touches rapides typées, JSON de `[QuickPreset]`. Vide tant que l'ancienne
    /// clé `presetsMl` fait foi (`migrateLegacyPresetsIfNeeded`).
    @AppStorage(QuickPresetStorage.key) var quickPresetsRaw: String = ""
    /// Boissons intégrées masquées, JSON de `[String]`.
    @AppStorage("hiddenDrinks") var hiddenDrinksRaw: String = ""
    @AppStorage("lastResetDate") var lastResetDateString: String = ""
    /// Total du jour de la v1. Lu une seule fois, par la migration vers le journal.
    @AppStorage("currentMl") var storedCurrentMl: Double = 0.0
    // MARK: - Réglages publiés
    //
    // `@AppStorage` est conçu pour les vues : dans un `ObservableObject`, il lit et
    // écrit correctement UserDefaults mais n'émet AUCUN `objectWillChange`. Les
    // vues ne voyaient donc pas les changements de réglages, et l'app compensait
    // par des minuteurs de rafraîchissement — dont celui qui reconstruisait
    // l'icône de la barre de menu deux fois par seconde (cf. AUDIT § P1-1, P2-1).
    // Chaque réglage lu par une vue émet donc explicitement, AVANT le changement,
    // comme l'exige le contrat d'ObservableObject.

    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false {
        willSet { objectWillChange.send() }
        didSet {
            scheduleNotifications()
            updateCallDetector()
            if remindersActive {
                checkReminderStatus()
            } else {
                showReminderBadge = false
            }
        }
    }
    @AppStorage("notificationInterval") var storedNotificationInterval: String = NotificationInterval.thirtyMinutes.rawValue
    @AppStorage("customNotificationMinutes") var customNotificationMinutes: Int = 60 {
        willSet { objectWillChange.send() }
    }
    /// Mode « Ne pas déranger » choisi par l'utilisateur. C'est une intention :
    /// la synchronisation avec Concentration ne l'écrit jamais. L'état effectif
    /// est `isQuietMode` (cf. AUDIT § P1-7).
    @AppStorage("doNotDisturb") var doNotDisturb: Bool = false {
        willSet { objectWillChange.send() }
        didSet {
            guard oldValue != doNotDisturb else { return }
            quietModeDidChange()
        }
    }

    /// Un mode de concentration macOS est actif. Renseigné par
    /// `FocusModeMonitor` quand la synchronisation est activée, jamais persisté.
    @Published private(set) var focusIsActive = false

    /// Les rappels prennent la forme d'une pastille plutôt que d'une
    /// notification système. Le mode DnD ne désactive pas les rappels.
    var isQuietMode: Bool {
        doNotDisturb || (focusModeAutoSync && focusIsActive) || focusFilterQuiet
    }

    /// Posé par le filtre de Concentration (`HydroBarFocusFilter`) : vrai tant
    /// qu'une Concentration configurée pour cela est active. Persisté, pour
    /// survivre à un redémarrage de l'app pendant la Concentration.
    @AppStorage("focusFilterQuiet") private(set) var focusFilterQuiet: Bool = false {
        willSet { objectWillChange.send() }
    }

    func setFocusFilterQuiet(_ quiet: Bool) {
        guard focusFilterQuiet != quiet else { return }
        let wasQuiet = isQuietMode
        focusFilterQuiet = quiet
        if isQuietMode != wasQuiet { quietModeDidChange() }
    }

    /// Jusqu'ici la synchro Concentration écrivait `doNotDisturb`, et
    /// l'interrupteur manuel était désactivé pendant ce temps : avec la synchro
    /// active, la valeur stockée vient du Focus, pas de l'utilisateur. On la
    /// remet à zéro une fois, sinon un Focus en cours lors de la mise à jour
    /// laisserait le DnD allumé indéfiniment.
    private static func migrateFocusOwnedDoNotDisturb() {
        let defaults = UserDefaults.standard
        let key = "migration.focusOwnedDoNotDisturb"
        guard !defaults.bool(forKey: key) else { return }
        if defaults.bool(forKey: "focusModeAutoSync") {
            defaults.set(false, forKey: "doNotDisturb")
        }
        defaults.set(true, forKey: key)
    }

    /// Point d'entrée unique de `FocusModeMonitor`. Auparavant le moniteur
    /// écrivait `doNotDisturb` — le réglage de l'utilisateur — en coupant puis
    /// rétablissant la synchronisation pour éviter une cascade de didSet ; la fin
    /// d'une concentration effaçait aussi un DnD activé à la main.
    func setFocusActive(_ active: Bool) {
        guard focusIsActive != active else { return }
        let wasQuiet = isQuietMode
        focusIsActive = active
        if isQuietMode != wasQuiet { quietModeDidChange() }
    }

    private func quietModeDidChange() {
        guard remindersActive else { return }
        scheduleNotifications()
        checkReminderStatus()
    }

    @AppStorage("focusModeAutoSync") var focusModeAutoSync: Bool = false {
        willSet { objectWillChange.send() }
        didSet {
            guard oldValue != focusModeAutoSync else { return }
            // Lu avant setAutoSync, qui remet focusIsActive à false à la désactivation.
            let focusWasSilencing = focusIsActive && !doNotDisturb
            #if os(macOS)
            FocusModeMonitor.shared.setAutoSync(focusModeAutoSync)
            #endif
            if focusWasSilencing { quietModeDidChange() }
        }
    }

    /// La langue s'applique au prochain lancement : l'app lit `AppleLanguages`
    /// au démarrage. Voir le sélecteur de langue dans les réglages.
    @AppStorage("appLanguage") var appLanguage: String = "system" {
        willSet { objectWillChange.send() }
        didSet { Self.applyLanguagePreference(appLanguage) }
    }

    /// Écrit la préférence que le système lit au lancement. Revenir à « Système »
    /// doit effacer la surcharge : l'ancien code ne l'effaçait jamais, et l'app
    /// restait dans la dernière langue choisie.
    static func applyLanguagePreference(_ language: String) {
        if language == "system" {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.set([language], forKey: "AppleLanguages")
        }
    }

    @AppStorage("debugModeEnabled") var debugModeEnabled: Bool = false {
        willSet { objectWillChange.send() }
    }

    /// Autorise `hydrobar://reset` et `hydrobar://set-goal` à s'exécuter sans alerte
    /// de confirmation. Désactivé par défaut : n'importe quelle page web peut
    /// déclencher un schéma d'URL. Voir docs/specs/DEEP_LINKS.md § 4.1.
    @AppStorage("allowDestructiveDeepLinks") var allowDestructiveDeepLinks: Bool = false {
        willSet { objectWillChange.send() }
    }

    // MARK: - Plage horaire active
    // Sert au repère d'allure de l'anneau et borne les rappels (F6).

    @AppStorage("activeHoursStart") var activeHoursStart: Int = HydrationPace.defaultStartHour {
        willSet { objectWillChange.send() }
        didSet { scheduleNotifications() }
    }

    @AppStorage("activeHoursEnd") var activeHoursEnd: Int = HydrationPace.defaultEndHour {
        willSet { objectWillChange.send() }
        didSet { scheduleNotifications() }
    }

    // MARK: - Pause des rappels (F19)

    /// Fin de la dernière pause, même passée, en secondes depuis 1970 ; 0 sans pause ; négatif : « Reprendre ».
    @AppStorage("remindersSnoozedUntil") var snoozedUntilTimestamp: Double = 0

    /// Fin de pause déjà traitée ici (`resumeRemindersIfSnoozeEnded`).
    var handledSnoozeEnd: Double = 0

    /// Icône de barre de menu en couleur, comme avant la v2. Par défaut,
    /// l'icône est monochrome (« template ») et suit la barre de menu.
    @AppStorage("coloredMenuBarIcon") var coloredMenuBarIcon: Bool = false {
        willSet { objectWillChange.send() }
    }

    @AppStorage("menuBarIconStyle") var menuBarIconStyle: MenuBarIconStyle = .pieRing {
        willSet { objectWillChange.send() }
    }
    
    // MARK: - Journal des prises (F5)

    /// Source de vérité : un événement par prise. Tout le reste en est dérivé —
    /// le total du jour comme l'historique des statistiques.
    @Published private(set) var log = IntakeLog() {
        didSet { refreshDerivedState() }
    }

    /// Journal, annulation et bascule de jour : la logique testable vit dans
    /// HydroBarCore. Le manager publie son état et déclenche les effets
    /// (rappels, widget, célébration).
    let journal: HydrationStore
    /// Tampons et observation des réglages synchronisés (spec § 6.1).
    let settingsSync = SettingsSyncStore()

    /// Fichier du journal, lu une fois au lancement (le store, lui, y écrit).
    let logFile: IntakeLogStore
    /// Le journal est redevenu lisible (HydrationManager+Journal.swift).
    let journalAvailability = PassthroughSubject<Void, Never>()

    /// Total du jour, dérivé du journal (plus l'appui long en cours). Ce n'est
    /// plus une valeur stockée : l'ancien total en cache était archivé à la
    /// bascule de jour, et c'est ce mécanisme qui a effacé l'historique au
    /// lancement et attribué des verres à la veille (cf. AUDIT § R3-1, R3-5).
    ///
    /// Écriture interne et non `private(set)` : l'appui long la fait avancer
    /// (HydrationManager+Hold.swift). Rien d'autre ne l'écrit hors de la classe.
    @Published var currentMl: Double = 0.0

    /// Émet la quantité de chaque prise ajoutée, quelle que soit sa source
    /// (popover, raccourci, intent, widget, deep link). L'AppDelegate s'en sert
    /// pour confirmer visuellement un ajout fait sans ouvrir le popover.
    let intakeAdded = PassthroughSubject<Double, Never>()

    /// Prises du jour, de la plus récente à la plus ancienne.
    var todayEvents: [IntakeEvent] {
        journal.todayEvents
    }

    func refreshDerivedState() {
        let calendar = Calendar.current
        historyEntries = log.dailyEntries(calendar: calendar, defaultGoal: targetMl)
        currentMl = log.total(on: Date(), calendar: calendar) + (holdSessionTotal ?? 0) * holdDrink.factor
        refreshStreak()
    }

    /// Recopie le journal du store dans la propriété publiée, ce qui
    /// rafraîchit le total et l'historique (didSet de `log`).
    func publishJournal() {
        log = journal.log
    }
    
    // MARK: - Journalisation et diagnostic

    static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "hydration")

    /// Dernier problème de persistance rencontré, affiché en mode debug.
    /// Mieux vaut un message visible qu'un historique disparu sans trace.
    @Published private(set) var lastDataIssue: String?

    /// Une entrée par jour, avec l'objectif de ce jour-là. Dérivé du journal,
    /// jamais écrit directement.
    @Published private(set) var historyEntries: [HistoryEntry] = []

    /// La série calme, dérivée du journal (cf. HydrationManager+Streak.swift).
    @Published var streakStatus: StreakStatus = .empty

    /// Jalons à célébrer sur cet appareil.
    let milestones = MilestoneTracker()

    /// Masquer la série ne supprime rien : le calcul continue en silence.
    @AppStorage("showStreak") var showStreak: Bool = true {
        willSet { objectWillChange.send() }
    }

    /// Pack Soutien débloqué, recopié depuis SupportStore par l'app (le manager
    /// n'importe pas StoreKit) via `applySupportState(unlocked:)`. Réécrit le
    /// cliché du widget avec le bon thème.
    @Published private(set) var supportUnlocked = false {
        didSet { if supportUnlocked != oldValue { writeWidgetSnapshot() } }
    }

    /// Le store a établi l'état de déblocage. Avant, `supportUnlocked == false`
    /// veut dire « pas encore su » : le cliché du widget garde alors son thème,
    /// au lieu de repasser un acheteur à Océan (rafraîchissement en arrière-plan,
    /// action de notification, écriture avant la fin de la lecture StoreKit).
    private(set) var supportStateKnown = false

    /// Seule entrée de l'état du pack : à appeler avec chaque valeur établie du store.
    func applySupportState(unlocked: Bool) {
        let firstResolution = !supportStateKnown
        supportStateKnown = true
        if supportUnlocked != unlocked {
            supportUnlocked = unlocked
        } else if firstResolution && AppGroupStore.read().ringTheme != effectiveRingTheme.rawValue {
            // Même valeur qu'au départ, mais le cliché porte peut-être encore
            // le thème d'un achat remboursé, ou rien du tout.
            writeWidgetSnapshot()
        }
    }

    /// Choix d'apparence du pack, locaux à l'appareil (spec § 5.5). Lus via
    /// `ringTheme` et `wallpaperStyle` (HydrationManager+Appearance.swift).
    @AppStorage("ringTheme") var ringThemeRaw: String = RingTheme.ocean.rawValue
    @AppStorage("wallpaperStyle") var wallpaperStyleRaw: String = WallpaperStyle.origin.rawValue
    @Published var showReminderBadge: Bool = false
    /// Notifications permises par le système sur cet appareil : en mémoire,
    /// jamais synchronisé (ReminderDeviceState.swift).
    @Published var notificationPermission: NotificationPermission = .authorized
    var hasRequestedNotificationPermission = false
    
    // MARK: - Session « Hold to Add »

    /// Total ajouté depuis le début de l'appui en cours ; `nil` hors appui.
    /// Pendant un appui, les effets coûteux — reprogrammation des notifications,
    /// entrée d'annulation, écriture sur disque — sont reportés à la fin, au lieu
    /// d'être répétés 20 fois par seconde (cf. AUDIT § P2-2).
    /// Interne pour HydrationManager+Hold.swift seul.
    var holdSessionTotal: Double?

    /// Total de l'appui en cours, affiché sur le bouton pendant l'appui.
    /// Écriture interne et non `private(set)`, pour HydrationManager+Hold.swift seul.
    @Published var holdTotalMl: Double = 0
    /// La boisson de l'appui en cours (iPhone, spec Personnalisation § 4.3).
    /// Interne pour HydrationManager+Hold.swift seul.
    var holdDrink = DrinkCatalog.water

    // MARK: - Minuteurs

    /// Un seul minuteur, au lieu de deux minuteurs de 60 s distincts — chacun
    /// empêchait l'App Nap de son côté (cf. AUDIT § P2-4).
    /// Interne pour HydrationManager+Lifecycle.swift seul, qui le démarre.
    var minuteTimer: Timer?
    @AppStorage("lastWaterAddedDate") var lastWaterAddedDateString: String = ""

    // MARK: - Computed Properties
    /// Borné à la lecture aussi : un objectif de 0 stocké par une version
    /// antérieure (cf. AUDIT § P0-2) diviserait par zéro partout où l'on
    /// calcule une progression.
    var targetMl: Double {
        get { clampedGoal(plannedGoal(on: Date())) }
        // Les écritures (réglages, intents, deep links) visent l'objectif par
        // défaut ; une surcharge du jour reste prioritaire.
        set { defaultTargetMl = newValue }
    }

    /// Objectif par défaut, celui des jours sans surcharge.
    var defaultTargetMl: Double {
        get { clampedGoal(storedTargetMl) }
        set {
            objectWillChange.send()
            storedTargetMl = newValue
            goalDidChange()
        }
    }

    // MARK: - Objectif par jour de la semaine

    @AppStorage("weekdayGoals") var weekdayGoalsRaw: String = ""

    var weekdayGoals: WeekdayGoals {
        get { WeekdayGoals.decode(weekdayGoalsRaw) }
        set {
            objectWillChange.send()
            weekdayGoalsRaw = newValue.encoded()
            goalDidChange()
        }
    }

    func clampedGoal(_ goal: Double) -> Double {
        min(max(goal, HydrationLimits.goal.lowerBound), HydrationLimits.goal.upperBound)
    }

    func goalDidChange() {
        // Le jour se juge contre l'objectif qu'il avait : on le note.
        journal.setTodayGoal(targetMl)
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }

    // MARK: - Mode gourde

    @AppStorage("bottleModeEnabled") var bottleModeEnabled: Bool = false {
        willSet { objectWillChange.send() }
        // Les rappels proposent alors les niveaux de la gourde, et les
        // catégories (dont « Après le sport ») les reprennent.
        didSet {
            refreshNotificationCategories()
            scheduleNotifications()
        }
    }
    @AppStorage("bottleCapacityMl") var bottleCapacityMl: Double = Bottle.defaultCapacityMl {
        willSet { objectWillChange.send() }
        didSet { bottleCapacityDidChange() }
    }
    /// Dernière contenance vue ici : une contenance reçue d'iCloud est déjà
    /// dans les réglages quand on l'apprend.
    var knownBottleCapacityMl = UserDefaults.standard.object(forKey: "bottleCapacityMl") as? Double ?? Bottle.defaultCapacityMl
    /// Numéro de la gourde en cours, valable pour `bottleDayKey` seulement :
    /// chaque journée repart de la première gourde.
    @AppStorage("bottleNumber") var bottleNumber: Int = 1
    @AppStorage("bottleDay") var bottleDayKey: String = ""

    // MARK: - Jours off (logique : HydrationManager+Days.swift)

    @AppStorage("dayPlan") var dayPlanRaw: String = ""
    /// Type de journée imposé par le filtre de Concentration, vide sinon.
    @AppStorage("focusDayKind") var focusDayKindRaw: String = ""
    /// Dernier plan décodé : le planificateur et les vues le lisent souvent.
    var dayPlanCache: (raw: String, plan: DayPlan)?

    // MARK: - Preset suggéré (logique : HydrationManager+Features.swift)

    /// Quantités dont l'utilisateur a refusé la suggestion.
    @AppStorage("dismissedPresetSuggestions") var dismissedSuggestionsRaw: String = ""

    var selectedUnit: AppUnit {
        get {
            AppUnit(rawValue: storedSelectedUnitRaw) ?? .cl
        }
        set {
            objectWillChange.send()
            storedSelectedUnitRaw = newValue.rawValue
            refreshNotificationCategories()
            // Le texte des rappels déjà programmés cite des quantités dans l'ancienne unité.
            scheduleNotifications()
            syncToAppGroup()
        }
    }
    
    /// Les touches rapides. Une touche dont la boisson perso est archivée
    /// revient à l'eau.
    var quickPresets: [QuickPreset] {
        get {
            QuickPresetStorage.resolvingArchived(
                QuickPresetStorage.load(quickRaw: quickPresetsRaw,
                                        legacyRaw: UserDefaults.standard.string(forKey: QuickPresetStorage.legacyKey)),
                custom: log.customDrinks)
        }
        set {
            objectWillChange.send()
            quickPresetsRaw = QuickPresetStorage.encode(newValue)
            // Les boutons des notifications et le widget affichent les touches.
            refreshNotificationCategories()
            syncToAppGroup()
        }
    }

    /// Volumes des touches, pour les écrans qui ne montrent que des quantités
    /// (accueil, notifications).
    var presetVolumesMl: [Double] { quickPresets.map(\.ml) }
    
    var notificationInterval: NotificationInterval {
        get {
            NotificationInterval(rawValue: storedNotificationInterval) ?? .thirtyMinutes
        }
        set {
            objectWillChange.send()
            storedNotificationInterval = newValue.rawValue
            if remindersActive {
                scheduleNotifications()
                checkReminderStatus()
            }
        }
    }
    
    // MARK: - Initialization
    private init(store: IntakeLogStore = .applicationSupport()) {
        self.logFile = store
        self.journal = HydrationStore(persistence: store)
        // Avant toute lecture de `doNotDisturb` (programmation des rappels).
        Self.migrateFocusOwnedDoNotDisturb()
        journal.onSaveError = { [weak self] error in
            Self.logger.error("Échec d'écriture du journal: \(error.localizedDescription, privacy: .public)")
            self?.report(issue: String(format: String(localized: "Could not save %@.",
                                                      comment: "Data issue: write failure, %@ is a file name"),
                                       IntakeLogStore.fileName))
        }

        loadLog()
        migrateLegacyPresetsIfNeeded()
        #if DEBUG
        applyDrinkDemoIfRequested()
        #endif
        // Les réglages synchronisés sont observés à partir d'ici : les
        // migrations, juste au-dessus, ne sont pas des modifications. Journal
        // illisible : à son retour seulement (JournalHost.swift).
        observeSettingsIfReadable()
        // Lancé un autre jour que le précédent : le widget montre encore la
        // veille. L'ancienne bascule le rafraîchissait au lancement ; on garde
        // ce geste. La date persistée ne sert plus qu'à cela et à la migration
        // de l'ancien format (lue par loadLog() juste au-dessus).
        let calendar = Calendar.current
        let launchedOnANewDay = DateFormat.iso8601.date(from: lastResetDateString)
            .map { calendar.startOfDay(for: $0) < calendar.startOfDay(for: Date()) } ?? false
        updateLastResetDate()
        if launchedOnANewDay { syncToAppGroup() }
        refreshDerivedState()
        refreshNotificationCategories()
        #if os(macOS)
        CallDetector.shared.onChange = { [weak self] inCall in
            if inCall { self?.scheduleNotifications() } else { self?.callDidEnd() }
        }
        updateCallDetector()
        #endif
        
        // Initialiser la date de dernière consommation si elle n'existe pas
        if getLastWaterAddedDate() == nil {
            updateLastWaterAddedDate()
        }
        
        if remindersActive {
            scheduleNotifications()
        }
        setupTimers()

        #if os(macOS)
        // Démarrer la surveillance du Focus Mode
        FocusModeMonitor.shared.startMonitoring(manager: self)

        // Activer la synchronisation automatique si elle était activée
        if focusModeAutoSync {
            FocusModeMonitor.shared.setAutoSync(true)
        }
        #endif

        // Les prises du widget notées app fermée ne sont pas appliquées ici :
        // l'app le fait après avoir démarré la synchro, qui doit les voir
        // passer (`AppDelegate.startSync()` sur Mac, le lancement sur iPhone).
        // Observe future widget taps while the app is running in background
        setupAppGroupObserver()
    }
    
    deinit {
        minuteTimer?.invalidate()
    }

    // MARK: - Rappels intelligents (F6)

    /// « S'adapter à mon rythme » : premier rappel plus tôt en cas de retard,
    /// les suivants espacés tant qu'on n'y répond pas. Activé par défaut.
    @AppStorage("adaptiveReminders") var adaptiveReminders: Bool = true {
        willSet { objectWillChange.send() }
        didSet { scheduleNotifications() }
    }

    /// Écran en veille ou session inactive : inutile de rappeler quelqu'un qui
    /// n'est pas devant son Mac. Les rappels reprennent au réveil.
    var isUserAway = false

    /// Premier rappel programmé. Une fois passé, le minuteur replanifie : la
    /// série programmée est finie, et l'allure a pu changer depuis.
    var nextPlannedReminder: Date?

    /// Dernier rappel d'après appel, à venir ou passé (Mac).
    var afterCallReminder: Date?

    /// Une notification une heure avant la fin de la journée, si l'objectif
    /// n'est pas atteint.
    @AppStorage("lastCallEnabled") var lastCallEnabled: Bool = true {
        willSet { objectWillChange.send() }
        didSet { scheduleNotifications() }
    }

    /// Pas de rappel pendant un appel ou une visio (micro ou caméra utilisés).
    @AppStorage("holdRemindersDuringCalls") var holdRemindersDuringCalls: Bool = true {
        willSet { objectWillChange.send() }
        didSet { updateCallDetector() }
    }

    // MARK: - Bilan de la semaine (F6)

    @AppStorage("weeklySummaryEnabled") var weeklySummaryEnabled: Bool = true {
        willSet { objectWillChange.send() }
        didSet { scheduleNotifications() }
    }
    /// Semaine du dernier bilan envoyé par le minuteur (cf. HydrationManager+WeeklySummary.swift).
    @AppStorage("lastWeeklySummaryWeek") var lastWeeklySummaryWeek: String = ""

    // MARK: - Objectif atteint

    /// Jour de la dernière célébration, pour n'en envoyer qu'une par jour même
    /// si l'utilisateur annule puis repasse la barre.
    @AppStorage("lastGoalCelebrationDay") var lastGoalCelebrationDay: String = ""

    // MARK: - Persistance du journal

    func report(issue: String) {
        DispatchQueue.main.async { [weak self] in
            // Une écriture qui échoue en boucle (disque plein, pendant
            // « Hold to Add ») republierait sinon le même texte 20 fois par seconde.
            guard let self, self.lastDataIssue != issue else { return }
            self.lastDataIssue = issue
        }
    }

    // MARK: - Persistance différée

    /// L'instantané du widget passe par un délai unique (le journal, lui, est
    /// écrit à chaque prise). Avant, chaque gorgée de « Hold to Add » réécrivait les deux
    /// fichiers d'historique, encodait l'instantané du widget et le stockait,
    /// 20 fois par seconde ; seul le rechargement du widget était différé
    /// (cf. AUDIT § P2-2). Les écritures atomiques de P3-3 rendaient le problème
    /// plus coûteux encore : chaque écriture ajoute un fichier temporaire et un
    /// renommage.
    /// Interne pour HydrationManager+Widget.swift seul.
    var pendingPersist: DispatchWorkItem?
}
