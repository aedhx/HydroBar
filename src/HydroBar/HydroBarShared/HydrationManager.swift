import Foundation
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import UserNotifications
import WidgetKit
import Combine
import os

// MARK: - MenuBarIconStyle Enum
enum MenuBarIconStyle: String, CaseIterable, Codable {
    // Valeurs brutes stockées dans les préférences : ne pas les traduire ni
    // les renommer. L'affichage passe par `localizedName`.
    case pieRing = "Pie Ring"
    case percentage = "Percentage"
    case drop = "Drop"
    case gauge = "Gauge"

    var localizedName: String {
        switch self {
        case .pieRing:    return String(localized: "Pie Ring", comment: "Menu bar icon style: progress ring")
        case .percentage: return String(localized: "Percentage", comment: "Menu bar icon style: percentage text")
        case .drop:       return String(localized: "Drop", comment: "Menu bar icon style: water drop that fills up (Support pack)")
        case .gauge:      return String(localized: "Gauge", comment: "Menu bar icon style: vertical gauge that fills up (Support pack)")
        }
    }
}

extension MenuBarIconStyle: PackItem {
    var isFree: Bool { self == .pieRing || self == .percentage }
    static let defaultItem = MenuBarIconStyle.pieRing
}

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
    @AppStorage("lastResetDate") private var lastResetDateString: String = ""
    /// Total du jour de la v1. Lu une seule fois, par la migration vers le journal.
    @AppStorage("currentMl") private var storedCurrentMl: Double = 0.0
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

    // MARK: - Autorisation des notifications

    /// Active ou coupe les rappels. À l'activation, demande l'autorisation des
    /// notifications si elle n'a jamais été demandée — au moment où
    /// l'utilisateur en exprime le besoin, et non plus au premier lancement,
    /// avant qu'il ait compris à quoi sert l'app (roadmap F8).
    ///
    /// - Parameter completion: `false` si le système a refusé ; les rappels
    ///   restent alors coupés.
    func setRemindersEnabled(_ enabled: Bool, completion: ((Bool) -> Void)? = nil) {
        guard enabled else {
            notificationsEnabled = false
            completion?(true)
            return
        }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            let finish: (Bool) -> Void = { granted in
                DispatchQueue.main.async {
                    // Refusé : rien ne s'écrit (ReminderDeviceState.swift).
                    self.remindersRequestAnswered(granted: granted)
                    completion?(granted)
                }
            }
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in finish(granted) }
            case .denied:
                finish(false)
            default:
                finish(true)
            }
        }
    }

    /// Ouvre les réglages de notifications de HydroBar dans Réglages Système
    /// (Mac) ou dans Réglages (iPhone).
    func openNotificationSettings() {
        #if os(macOS)
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(bundleID)") {
            NSWorkspace.shared.open(url)
        }
        #else
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    // MARK: - Pause des rappels (F19)

    /// Fin de la pause, en secondes depuis 1970 ; 0 sans pause.
    @AppStorage("remindersSnoozedUntil") var snoozedUntilTimestamp: Double = 0

    /// Fin de la pause en cours, ou `nil`.
    var remindersSnoozedUntil: Date? {
        snoozedUntilTimestamp > Date().timeIntervalSince1970
            ? Date(timeIntervalSince1970: snoozedUntilTimestamp)
            : nil
    }

    func snoozeReminders(_ option: SnoozeOption) {
        objectWillChange.send()
        snoozedUntilTimestamp = option.endDate(from: Date(),
                                               activeStartHour: todayRules.startHour,
                                               activeEndHour: todayRules.endHour,
                                               calendar: .current).timeIntervalSince1970
        scheduleNotifications()
    }

    func resumeReminders() {
        objectWillChange.send()
        snoozedUntilTimestamp = 0
        scheduleNotifications()
    }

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

    /// Total du jour, dérivé du journal (plus l'appui long en cours). Ce n'est
    /// plus une valeur stockée : l'ancien total en cache était archivé à la
    /// bascule de jour, et c'est ce mécanisme qui a effacé l'historique au
    /// lancement et attribué des verres à la veille (cf. AUDIT § R3-1, R3-5).
    @Published private(set) var currentMl: Double = 0.0

    /// Émet la quantité de chaque prise ajoutée, quelle que soit sa source
    /// (popover, raccourci, intent, widget, deep link). L'AppDelegate s'en sert
    /// pour confirmer visuellement un ajout fait sans ouvrir le popover.
    let intakeAdded = PassthroughSubject<Double, Never>()

    /// Prises du jour, de la plus récente à la plus ancienne.
    var todayEvents: [IntakeEvent] {
        journal.todayEvents
    }

    private func refreshDerivedState() {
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
    private var holdSessionTotal: Double?

    /// Total de l'appui en cours, affiché sur le bouton pendant l'appui.
    @Published private(set) var holdTotalMl: Double = 0
    /// La boisson de l'appui en cours (iPhone, spec Personnalisation § 4.3).
    private var holdDrink = DrinkCatalog.water

    /// `drink` : la boisson du geste ; l'anneau suit sa part comptée pendant
    /// l'appui. L'eau par défaut (Mac).
    func beginHoldSession(drink: DrinkKind = DrinkCatalog.water) {
        holdDrink = drink
        holdSessionTotal = 0
        holdTotalMl = 0
    }

    /// Pendant l'appui, rien n'est écrit dans le journal : seul l'affichage
    /// suit. Le geste entier devient une seule prise à la fin.
    func addHeldWater(_ ml: Double) {
        guard let total = holdSessionTotal else { return }
        holdSessionTotal = total + ml
        holdTotalMl = total + ml
        refreshDerivedState()
    }

    /// Clôt l'appui : une seule prise dans le journal, une seule entrée
    /// d'annulation, une seule reprogrammation des notifications.
    /// - Returns: la prise ajoutée, `nil` si l'appui n'a rien ajouté.
    @discardableResult
    func endHoldSession() -> IntakeEvent? {
        guard let total = holdSessionTotal else { return nil }
        holdSessionTotal = nil
        holdTotalMl = 0
        var event: IntakeEvent?
        if total > 0 {
            event = addDrink(amount: total, drink: holdDrink)
        } else {
            refreshDerivedState()
        }
        holdDrink = DrinkCatalog.water
        flushPendingWrites()
        return event
    }

    // MARK: - Minuteurs

    /// Un seul minuteur, au lieu de deux minuteurs de 60 s distincts — chacun
    /// empêchait l'App Nap de son côté (cf. AUDIT § P2-4).
    private var minuteTimer: Timer?
    @AppStorage("lastWaterAddedDate") var lastWaterAddedDateString: String = ""

    /// iPhone : l'app revient au premier plan, ou une tâche de fond la
    /// réveille. Rattrape ce que le minuteur n'a pas pu faire pendant la
    /// suspension : changement de jour, fin de pause, prises ajoutées depuis
    /// un widget, rappels à reprogrammer. Le Mac, toujours actif, ne s'en
    /// sert pas.
    func catchUp() {
        // Rappels empilés pendant la suspension : seul le plus récent reste.
        keepOnlyLatestDeliveredReminder()
        refreshNotificationAuthorization()
        rollOverIfNewDay()
        resumeRemindersIfSnoozeEnded()
        // Des prises appliquées ont déjà reprogrammé les rappels.
        let appliedDrinks = applyPendingWidgetDrinks()
        if remindersActive, !appliedDrinks { scheduleNotifications() }
        checkReminderStatus()
    }
    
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
    }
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
        // migrations, juste au-dessus, ne sont pas des modifications.
        settingsSync.startObserving()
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
    
    // MARK: - Chargement du journal

    /// Charge le journal, ou le construit depuis l'ancien format au premier
    /// lancement de la v2.
    private func loadLog() {
        switch logFile.load() {
        case .loaded(let loaded):
            journal.replaceLog(loaded, persist: false)
        case .missing:
            journal.replaceLog(migratedLegacyLog(), persist: true)
            // Le total en cours est désormais dans le journal. Laissé en place, il
            // serait repris une seconde fois par une migration de secours.
            storedCurrentMl = 0
        case .newerVersion(let newer):
            // Écrit par une version plus récente de HydroBar : on l'affiche
            // tel qu'on a pu le lire, sans jamais l'écrire (spec § 4).
            Self.logger.error("Journal d'une version plus récente (v\(newer.version, privacy: .public)) : lecture seule")
            journal.replaceLog(newer, persist: false)
        case .corrupt(let backupName):
            Self.logger.error("Journal illisible, mis de côté sous \(backupName ?? "—", privacy: .public)")
            if let backupName {
                report(issue: String(format: String(localized: "%@ was unreadable and has been set aside as %@.",
                                                    comment: "Data issue: corrupt file quarantined; %@ are file names"),
                                     IntakeLogStore.fileName, backupName))
            } else {
                report(issue: String(format: String(localized: "%@ is unreadable.",
                                                    comment: "Data issue: unreadable file"),
                                     IntakeLogStore.fileName))
            }
            // L'ancien historique, s'il existe, vaut mieux qu'un journal vide.
            journal.replaceLog(migratedLegacyLog(), persist: true)
        }
        publishJournal()
    }

    /// Reprend historyEntries.json et le total en cours stocké dans
    /// UserDefaults. Les journées passées deviennent un événement agrégé
    /// chacune ; l'ancien fichier reste en place.
    private func migratedLegacyLog() -> IntakeLog {
        let pendingDay = DateFormat.iso8601.date(from: lastResetDateString)
        return IntakeLog.migrating(history: logFile.loadLegacyHistory() ?? [],
                                   pendingDay: pendingDay,
                                   pendingMl: pendingDay == nil ? 0 : storedCurrentMl,
                                   defaultGoal: targetMl,
                                   calendar: .current)
    }

    // MARK: - Changement de jour

    /// Passe à la nouvelle journée si la date a changé.
    ///
    /// Avec le journal, il n'y a plus rien à archiver : les prises de la veille
    /// sont déjà enregistrées avec leur date. La bascule se contente de vider la
    /// pile d'annulation — on ne retire pas d'une journée neuve un verre bu la
    /// veille — et de rafraîchir le total affiché. Toujours appelée avant un
    /// ajout ou une annulation.
    ///
    /// - Returns: `true` si un changement de jour a eu lieu.
    @discardableResult
    func rollOverIfNewDay() -> Bool {
        guard journal.rollOverIfNewDay() else { return false }
        updateLastResetDate()
        refreshDerivedState()
        syncToAppGroup()
        return true
    }

    /// Planifie les vérifications périodiques et s'abonne aux événements système
    /// qui les rendent précises.
    private func setupTimers() {
        // Une vérification par minute suffit pour les rappels. La tolérance laisse
        // macOS regrouper ce réveil avec d'autres — l'ancien code n'en avait pas.
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            self?.rollOverIfNewDay()
            self?.resumeRemindersIfSnoozeEnded()
            self?.replanRemindersIfNeeded()
            self?.sendWeeklySummaryIfDue()
            // Filet de sécurité si une notification Darwin du widget s'est perdue.
            self?.applyPendingWidgetDrinks()
            self?.checkReminderStatus()
        }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer

        let center = NotificationCenter.default
        // Le système signale le changement de jour à minuit pile : la bascule
        // n'attend plus jusqu'à 60 s.
        center.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            self?.rollOverIfNewDay()
        }
        #if os(macOS)
        // Après une veille, les minuteurs repartent en retard : on rattrape tout
        // de suite. Avant, une nuit de veille laissait l'anneau sur la veille
        // jusqu'au premier tick.
        // Écran en veille, session verrouillée ou changée : plus de rappels
        // jusqu'au retour (F6). Ils s'empilaient dans le centre de notifications.
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspaceCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.isUserAway = true
                self?.scheduleNotifications()
            }
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            workspaceCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.isUserAway = false
                self?.scheduleNotifications()
            }
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.rollOverIfNewDay()
            self?.resumeRemindersIfSnoozeEnded()
            self?.checkReminderStatus()
        }
        #endif

        checkReminderStatus()
    }
    
    /// Intervalle effectif des rappels, en minutes.
    ///
    /// La valeur personnalisée est bornée ici aussi, et pas seulement dans le
    /// champ de saisie : une valeur stockée par une version antérieure (0, ou
    /// négative) ferait planter `UNTimeIntervalNotificationTrigger`, qui refuse
    /// un déclencheur répétitif de moins de 60 secondes.
    var reminderIntervalMinutes: Int {
        switch notificationInterval {
        case .thirtyMinutes:
            return 30
        case .twoHours:
            return 120
        case .custom:
            return min(max(customNotificationMinutes, HydrationLimits.reminderMinutes.lowerBound),
                       HydrationLimits.reminderMinutes.upperBound)
        }
    }

    /// Vérifie si un rappel doit être affiché (badge ou notification)
    func checkReminderStatus() {
        // La pastille remplace la notification en mode Ne pas déranger : elle
        // suit les mêmes règles que les rappels (plage active, objectif atteint).
        guard remindersActive, isQuietMode, remindersSnoozedUntil == nil else {
            showReminderBadge = false
            return
        }
        showReminderBadge = ReminderPlanner.isDue(reminderContext(now: Date()))
    }

    // MARK: - Rappels intelligents (F6)

    /// Cadence adaptative : resserrer les rappels quand l'utilisateur est en
    /// retard sur son allure. Activée par défaut.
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

    static let reminderIdentifierPrefix = ReminderSchedule.identifierPrefix
    static let maxPlannedReminders = ReminderSchedule.maxPlanned

    func reminderContext(now: Date) -> ReminderPlanner.Context {
        let calendar = Calendar.current
        let today = log.total(on: now, calendar: calendar)
        let behind = HydrationPace.deficitMl(currentMl: today,
                                             targetMl: targetMl,
                                             expectedFraction: expectedProgress) != nil
        return ReminderPlanner.Context(
            now: now,
            lastDrink: getLastWaterAddedDate() ?? now,
            intervalMinutes: reminderIntervalMinutes,
            activeStartHour: activeHoursStart,
            activeEndHour: activeHoursEnd,
            goalReachedToday: targetMl > 0 && today >= targetMl,
            behindPace: adaptiveReminders && behind,
            notBefore: remindersSnoozedUntil,
            calendar: calendar,
            dayRules: dayRulesProvider(now: now)
        )
    }

    private func replanRemindersIfNeeded() {
        guard let next = nextPlannedReminder, next <= Date() else { return }
        // Un rappel vient de partir : il remplace ceux restés affichés.
        keepOnlyLatestDeliveredReminder()
        scheduleNotifications()
    }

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

    #if os(macOS)
    var isInCall: Bool { holdRemindersDuringCalls && CallDetector.shared.isInCall }

    /// La détection ne tourne que si elle sert.
    func updateCallDetector() {
        if remindersActive && holdRemindersDuringCalls {
            CallDetector.shared.start()
        } else {
            CallDetector.shared.stop()
        }
    }
    #else
    /// iOS ne permet pas de savoir si un appel est en cours : jamais.
    var isInCall: Bool { false }
    func updateCallDetector() {}
    #endif

    // MARK: - Bilan de la semaine (F6)

    @AppStorage("weeklySummaryEnabled") var weeklySummaryEnabled: Bool = true {
        willSet { objectWillChange.send() }
    }
    @AppStorage("lastWeeklySummaryWeek") private var lastWeeklySummaryWeek: String = ""

    /// Appelée par le minuteur : le dernier jour de la semaine, une heure avant
    /// la fin de la plage active, une notification résume la semaine.
    private func sendWeeklySummaryIfDue() {
        guard remindersActive, weeklySummaryEnabled, !isQuietMode else { return }
        let now = Date()
        let hour = max(todayRules.endHour - 1, todayRules.startHour)
        guard let key = HydrationStats.weeklySummaryKeyIfDue(now: now, hour: hour,
                                                            lastSentKey: lastWeeklySummaryWeek)
        else { return }
        lastWeeklySummaryWeek = key

        let summary = HydrationStats.weekSummary(history: historyEntries, today: todayForStats)
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your week", comment: "Weekly summary notification title")
        var body = String(localized: "Goal reached \(summary.goalDays) days out of 7, \(displayValue(for: summary.averageMl)) a day on average.",
                              comment: "Weekly summary; first number is a day count, then an amount")
        if showStreak && currentStreak > 1 {
            body += " " + String(localized: "Current streak: \(currentStreak) days.",
                                       comment: "Weekly summary streak; the number is the streak length")
        }
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: "WEEKLY_SUMMARY", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Objectif atteint

    /// Jour de la dernière célébration, pour n'en envoyer qu'une par jour même
    /// si l'utilisateur annule puis repasse la barre.
    @AppStorage("lastGoalCelebrationDay") var lastGoalCelebrationDay: String = ""

    func celebrateIfGoalJustReached(previousTotal: Double) {
        let calendar = Calendar.current
        let now = Date()
        let dayKey = IntakeLog.dayKey(for: now, calendar: calendar)
        guard remindersActive, !isQuietMode,
              GoalCelebration.justReached(previousTotalMl: previousTotal,
                                          newTotalMl: journal.todayTotal, goalMl: targetMl),
              lastGoalCelebrationDay != dayKey
        else { return }
        lastGoalCelebrationDay = dayKey

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Goal reached!", comment: "Goal celebration notification title")
        let streak = showStreak ? currentStreak : 0
        content.body = streak > 1
            ? String(localized: "\(streak) days in a row. Well done!",
                          comment: "Goal celebration body; the number is the streak length")
            : String(localized: "You reached your daily goal. Well done!",
                     comment: "Goal celebration body without a streak")
        content.sound = .default
        let request = UNNotificationRequest(identifier: "GOAL_REACHED", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func updateLastResetDate() {
        lastResetDateString = DateFormat.iso8601.string(from: Date())
    }
    
    // MARK: - Public Methods
    
    /// Ajoute de l'eau, en ml. `bottle` : numéro de la gourde du jour, en mode gourde.
    @discardableResult
    func addWater(amount: Double, bottle: Int? = nil) -> IntakeEvent? {
        addDrink(amount: amount, drink: DrinkCatalog.water, bottle: bottle)
    }

    /// Ajoute une prise de `drink`, en ml de volume bu.
    /// - Returns: la prise ajoutée (l'écran Aujourd'hui propose de l'annuler).
    @discardableResult
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) -> IntakeEvent? {
        // Un verre bu après minuit appartient à la nouvelle journée.
        rollOverIfNewDay()
        // Total du journal, sans l'appui « Hold to Add » en cours que
        // `currentMl` inclut (AUDIT § R3-15).
        let previousTotal = journal.todayTotal
        guard let event = journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl) else { return nil }
        publishJournal()

        updateLastWaterAddedDate()
        showReminderBadge = false
        clearDeliveredReminders()
        // Replanifier les rappels à partir de cette prise.
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
        intakeAdded.send(amount)
        return event
    }

    /// Ajoute une prise oubliée, à une date passée (« j'ai oublié de noter
    /// hier »). Annulable. Une journée passée n'était jusqu'ici plus modifiable.
    func addPastDrink(amount: Double, at date: Date, drink: DrinkKind = DrinkCatalog.water) {
        rollOverIfNewDay()
        guard journal.addPast(amountMl: amount, at: date, drink: drink,
                              goalMl: clampedGoal(plannedGoal(on: date))) != nil else { return }
        publishJournal()
        if let last = getLastWaterAddedDate(), date > last {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: date)
        }
        scheduleNotifications()
        syncToAppGroup()
    }

    /// Supprime une prise du jour (journal du jour, F17). Annulable.
    func removeEvent(id: UUID) {
        rollOverIfNewDay()
        guard journal.remove(id: id) != nil else { return }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
    
    /// Fusionne une sauvegarde importée (F4). Seules les prises absentes sont
    /// ajoutées : importer deux fois la même sauvegarde ne change rien.
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
        let added = journal.importBackup(backup)
        publishJournal()
        syncToAppGroup()
        return added
    }

    /// Met à jour la date de dernière consommation d'eau
    private func updateLastWaterAddedDate() {
        lastWaterAddedDateString = DateFormat.iso8601.string(from: Date())
    }
    
    /// Récupère la date de dernière consommation d'eau
    func getLastWaterAddedDate() -> Date? {
        guard !lastWaterAddedDateString.isEmpty,
              let date = DateFormat.iso8601.date(from: lastWaterAddedDateString) else {
            return nil
        }
        return date
    }
    
    /// Annule la dernière action : un ajout, une suppression ou un reset.
    /// - Returns: true si une action a été annulée, false si la pile est vide
    @discardableResult
    func undo() -> Bool {
        // Pas d'annulation par-dessus minuit : la bascule vide la pile.
        rollOverIfNewDay()
        guard journal.undo() else { return false }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
        return true
    }

    /// Vérifie si une action peut être annulée
    var canUndo: Bool {
        journal.canUndo
    }

    /// Remet la journée à zéro en retirant ses prises. Annulable : l'annulation
    /// les remet toutes.
    func resetDay() {
        rollOverIfNewDay()
        journal.resetToday()
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
    
    // MARK: - UI Helper Methods
    
    /// Quantité formatée dans l'unité choisie, selon la locale.
    /// Délègue au formateur partagé avec le widget — voir `AppUnit.format(ml:)`.
    func displayValue(for ml: Double) -> String {
        selectedUnit.format(ml: ml)
    }

    /// Convertit une valeur d'affichage (dans l'unité choisie) vers ml
    /// - Parameter display: Valeur dans l'unité actuellement sélectionnée
    /// - Returns: Valeur équivalente en millilitres
    func mlValue(from display: Double) -> Double {
        return selectedUnit.toMl(display)
    }
    
    // MARK: - Persistance du journal

    private func report(issue: String) {
        DispatchQueue.main.async { [weak self] in
            // Une écriture qui échoue en boucle (disque plein, pendant
            // « Hold to Add ») republierait sinon le même texte 20 fois par seconde.
            guard let self, self.lastDataIssue != issue else { return }
            self.lastDataIssue = issue
        }
    }
    
    // MARK: - Computed Properties for Statistics
    
    private var todayForStats: HydrationStats.Today {
        HydrationStats.Today(date: Date(), amountMl: currentMl, targetMl: targetMl)
    }

    /// Somme des 7 derniers jours, aujourd'hui inclus.
    var weeklyTotal: Double {
        HydrationStats.total(lastDays: 7, history: historyEntries, today: todayForStats)
    }

    /// Moyenne quotidienne sur 7 jours : un jour sans consommation compte pour zéro.
    var dailyAverage: Double {
        weeklyTotal / 7.0
    }

    /// Les 12 derniers mois, pour la vue sur l'année et le bilan du mois.
    var monthlySummaries: [HydrationStats.MonthSummary] {
        HydrationStats.monthlySummaries(history: historyEntries, today: todayForStats)
    }

    /// Jours réguliers d'affilée : la série calme (cf. `StreakEngine`).
    var currentStreak: Int {
        streakStatus.current
    }

    // MARK: - Allure

    /// Fraction de l'objectif attendue à cet instant, au prorata de la plage active.
    /// `nil` avant le début de la plage : rien n'est encore attendu.
    var expectedProgress: Double? {
        let rules = todayRules
        return HydrationPace.expectedFraction(at: displayedNow, startHour: rules.startHour, endHour: rules.endHour)
    }

    /// Phrase complète pour VoiceOver : progression, quantités et allure. Partagée
    /// par l'anneau du popover et l'icône de la barre de menu.
    var progressAccessibilitySummary: String {
        let percentage = targetMl > 0 ? Int(currentMl / targetMl * 100) : 0
        let base = String(
            format: String(localized: "Hydration: %lld percent, %@ of %@",
                           comment: "VoiceOver description of the progress ring"),
            percentage, displayValue(for: currentMl), displayValue(for: targetMl)
        )
        guard expectedProgress != nil else { return base }
        if let deficit = paceDeficitMl {
            let behind = String(format: String(localized: "%@ behind",
                                               comment: "Pace caption when the user is behind schedule"),
                                displayValue(for: deficit))
            return "\(base). \(behind)"
        }
        return "\(base). " + String(localized: "On track", comment: "Pace caption when the user is on schedule")
    }

    /// Quantité manquante, en ml, pour être dans les temps. `nil` si à jour ou hors plage.
    var paceDeficitMl: Double? {
        HydrationPace.deficitMl(currentMl: currentMl,
                                targetMl: targetMl,
                                expectedFraction: expectedProgress)
    }

    /// Retourne un tableau complet de 30 jours avec HistoryEntry
    /// Génère des entrées avec amountMl: 0 pour les jours sans données
    func getLast30DaysData() -> [HistoryEntry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [HistoryEntry] = []
        
        // Générer les 30 derniers jours (du plus ancien au plus récent)
        for i in stride(from: 29, through: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            
            // Pour aujourd'hui, utiliser les données actuelles
            if calendar.isDate(date, inSameDayAs: today) {
                let todayEntry = HistoryEntry(date: date, amountMl: currentMl, targetMl: targetMl)
                result.append(todayEntry)
            } else if let entry = historyEntries.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                // Chercher l'entrée correspondante dans l'historique
                result.append(entry)
            } else {
                // Pas de données pour ce jour, créer une entrée avec amountMl: 0
                // Utiliser le targetMl actuel comme valeur par défaut
                let emptyEntry = HistoryEntry(date: date, amountMl: 0, targetMl: targetMl)
                result.append(emptyEntry)
            }
        }
        
        return result
    }
    
    /// Retourne les 7 derniers jours avec HistoryEntry (pour le graphique hebdomadaire)
    func getLast7DaysHistoryData() -> [HistoryEntry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [HistoryEntry] = []
        
        // Générer les 7 derniers jours (du plus ancien au plus récent)
        for i in stride(from: 6, through: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            
            // Pour aujourd'hui, utiliser les données actuelles
            if calendar.isDate(date, inSameDayAs: today) {
                let todayEntry = HistoryEntry(date: date, amountMl: currentMl, targetMl: targetMl)
                result.append(todayEntry)
            } else if let entry = historyEntries.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                // Chercher l'entrée correspondante dans l'historique
                result.append(entry)
            } else {
                // Pas de données pour ce jour, créer une entrée avec amountMl: 0
                // Utiliser le targetMl actuel comme valeur par défaut
                let emptyEntry = HistoryEntry(date: date, amountMl: 0, targetMl: targetMl)
                result.append(emptyEntry)
            }
        }
        
        return result
    }
    
    // MARK: - Notifications (HydrationManager+Notifications.swift)

    // MARK: - Widget → App Sync

    /// Écoute la notification Darwin que le widget poste après un ajout (cf.
    /// `AppGroupStore.widgetDidAddWaterNotification`). Le rappel C ne peut rien
    /// capturer : il passe par le singleton, qui vit autant que l'app.
    private func setupAppGroupObserver() {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            nil,
            { _, _, _, _, _ in
                DispatchQueue.main.async {
                    HydrationManager.shared.applyPendingWidgetDrinks()
                }
            },
            AppGroupStore.widgetDidAddWaterNotification as CFString,
            nil,
            .deliverImmediately
        )
    }

    /// Applique les prises notées par `AddWaterIntent` (widget, Centre de
    /// contrôle), chacune à l'heure de son tap : sur iPhone, l'app ne les lit
    /// qu'au retour au premier plan ou au rafraîchissement de fond suivant.
    /// Une prise du jour compte comme un ajout (pastille, rappels affichés,
    /// célébration) ; une prise d'un jour passé, comme une prise oubliée, sans
    /// notification d'objectif pour ce jour-là.
    /// - Returns: `true` si au moins une prise a été appliquée ; les rappels
    ///   sont alors déjà reprogrammés.
    @discardableResult
    func applyPendingWidgetDrinks() -> Bool {
        let drinks = journal.consumePendingDrinks(from: AppGroupStore.pendingDrinks)
        guard !drinks.isEmpty else { return false }
        // Une prise d'hier lue ce matin : la journée bascule d'abord.
        rollOverIfNewDay()
        let previousTotal = journal.todayTotal
        let goal = targetMl
        let now = Date()
        let previousLastDrink = getLastWaterAddedDate()
        var latestTap: Date?
        var addedTodayMl = 0.0
        for drink in drinks {
            guard let event = journal.addPending(drink, goalMl: goal) else { continue }
            if journal.calendar.isDate(event.date, inSameDayAs: now) { addedTodayMl += event.hydratedMl }
            latestTap = max(latestTap ?? event.date, event.date)
        }
        guard let latestTap else { return false }
        #if os(iOS)
        // Widget ou Centre de contrôle : les astuces correspondantes n'ont plus lieu d'être.
        TipLedger.noteQuickAdd()
        #endif
        publishJournal()
        // Les rappels partent de la dernière prise : l'heure du tap, pas celle de la lecture.
        if previousLastDrink.map({ latestTap > $0 }) ?? true {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: latestTap)
        }
        if addedTodayMl > 0 {
            showReminderBadge = false
            clearDeliveredReminders()
        }
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
        if addedTodayMl > 0 { intakeAdded.send(addedTodayMl) }
        return true
    }

    // MARK: - Persistance différée

    /// L'instantané du widget passe par un délai unique (le journal, lui, est
    /// écrit à chaque prise). Avant, chaque gorgée de « Hold to Add » réécrivait les deux
    /// fichiers d'historique, encodait l'instantané du widget et le stockait,
    /// 20 fois par seconde ; seul le rechargement du widget était différé
    /// (cf. AUDIT § P2-2). Les écritures atomiques de P3-3 rendaient le problème
    /// plus coûteux encore : chaque écriture ajoute un fichier temporaire et un
    /// renommage.
    private var pendingPersist: DispatchWorkItem?
    private static let persistDelay: TimeInterval = 0.5

    /// Conservé sous ce nom : c'est l'appel des points de mutation (objectif,
    /// unité, bascule de jour, ajout, annulation, reset).
    func syncToAppGroup() {
        schedulePersist()
    }

    private func schedulePersist() {
        pendingPersist?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.flushPendingWrites() }
        pendingPersist = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.persistDelay, execute: work)
    }

    /// Écrit immédiatement tout ce qui attend. Appelé à la fin d'un appui long et
    /// à la fermeture de l'app : un délai ne doit jamais coûter une donnée.
    func flushPendingWrites() {
        pendingPersist?.cancel()
        pendingPersist = nil
        writeWidgetSnapshot()
    }

    // MARK: - Debug Functions

    #if DEBUG
    /// Génère de fausses données d'historique pour les tests. Remplace tout
    /// l'historique passé : jamais compilé dans une version publiée.
    func generateFakeHistoryData() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var fake = IntakeLog(events: log.events(on: today, calendar: calendar))

        for offset in 1...29 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            fake.setGoal(targetMl, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            // Un jour sur dix vide ; sinon 3 à 8 prises, de 50 à 150 % de l'objectif.
            guard Int.random(in: 1...10) != 1 else { continue }
            let count = Int.random(in: 3...8)
            let dayTotal = targetMl * Double.random(in: 0.5...1.5)
            for index in 0..<count {
                let hour = 8 + index * 14 / count
                guard let date = calendar.date(byAdding: .hour, value: hour, to: day) else { continue }
                fake.add(IntakeEvent(date: date, amountMl: (dayTotal / Double(count)).rounded()))
            }
        }
        journal.replaceLog(fake, persist: true)
        publishJournal()
        syncToAppGroup()
    }
    #endif

    /// Teste l'envoi d'une notification immédiatement
    func testNotification() {
        let center = UNUserNotificationCenter.current()
        
        // Créer le contenu de la notification de test
        let content = UNMutableNotificationContent()
        content.title = "HydroBar"
        content.body = String(localized: "Test notification - Time to hydrate!", comment: "Test notification body")
        content.sound = .default
        content.categoryIdentifier = "HYDRATION_REMINDER"
        content.userInfo = ["presetIndex": 0, "isTest": true]
        
        // Créer une requête pour une notification immédiate (dans 1 seconde)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: "TEST_NOTIFICATION_\(UUID().uuidString)", content: content, trigger: trigger)
        
        // Envoyer la notification
        center.add(request) { error in
            if let error = error {
                Self.logger.error("Échec de la notification de test: \(error.localizedDescription, privacy: .public)")
            } else {
                Self.logger.debug("Notification de test envoyée")
            }
        }
    }
}
