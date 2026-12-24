//
//  HydroBarIntents.swift
//  HydroBar
//
//  App Intents (roadmap F2) : HydroBar dans Raccourcis, Spotlight et Siri.
//  Complément des deep links : un schéma d'URL ne renvoie rien, un intent
//  renvoie une valeur et une phrase.
//
//  Les intents s'exécutent dans le processus de l'app et passent par le même
//  `HydrationManager` et les mêmes bornes (`HydrationLimits`) que l'interface
//  et les deep links : un seul chemin d'écriture. Le widget garde son propre
//  intent, qui ne peut pas parler directement à l'app.
//

import AppIntents
import Foundation

// MARK: - Unité

enum IntentVolumeUnit: String, AppEnum {
    case milliliters
    case centiliters
    case liters
    case usFluidOunces
    case ukFluidOunces

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Unit"

    static let caseDisplayRepresentations: [IntentVolumeUnit: DisplayRepresentation] = [
        .milliliters: "ml",
        .centiliters: "cl",
        .liters: "L",
        .usFluidOunces: "US fl oz",
        .ukFluidOunces: "UK fl oz",
    ]

    var appUnit: AppUnit {
        switch self {
        case .milliliters:   return .ml
        case .centiliters:   return .cl
        case .liters:        return .liter
        case .usFluidOunces: return .oz
        case .ukFluidOunces: return .ozUK
        }
    }
}

// MARK: - Erreurs

enum HydroBarIntentError: Error, CustomLocalizedStringResourceConvertible {
    case amountOutOfRange
    case presetNotFound
    case nothingToUndo
    case daysOffDisabled
    case notLogged

    /// La phrase part traduite : Raccourcis et Siri l'affichent depuis leur propre
    /// processus et n'y trouvaient qu'une clé, en anglais.
    var localizedStringResource: LocalizedStringResource { "\(text)" }

    // Mêmes textes que les erreurs de deep links : déjà traduits.
    private var text: String {
        switch self {
        case .amountOutOfRange: String(localized: "Invalid or out-of-range amount.")
        case .presetNotFound: String(localized: "This preset does not exist.")
        case .nothingToUndo: String(localized: "Nothing to undo.")
        case .daysOffDisabled: String(localized: "Turn on Days Off in HydroBar's settings first.")
        case .notLogged: String(localized: "Nothing was logged. Open HydroBar to see why.")
        }
    }
}

/// Le journal refuse la prise : Raccourcis et Siri le disent, au lieu
/// d'annoncer un total inchangé. Mêmes textes que `ReadOnlyNotice`.
extension JournalRefusal: CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "\(text)" }

    private var text: String {
        switch self {
        case .unavailable:
            String(localized: "HydroBar can't read your log right now. Logging will resume as soon as it can.")
        case .newerVersion:
            String(localized: "This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.")
        }
    }
}

// MARK: - Résumé partagé

@MainActor
private func todaySummary(_ manager: HydrationManager) -> String {
    let percent = manager.targetMl > 0 ? ProgressPercent.whole(manager.currentMl / manager.targetMl) : 0
    return String(format: String(localized: "Today: %@ of %@ (%lld%%).",
                                 comment: "Intent result; amounts and percentage of the daily goal"),
                  manager.displayValue(for: manager.currentMl),
                  manager.displayValue(for: manager.targetMl),
                  percent)
}

/// Les réponses qui nomment des quantités. `format` : l'unité choisie.
enum IntentDialog {
    /// Un jour off, un objectif du jour de la semaine ou un bonus : celui
    /// d'aujourd'hui peut être différent, et avoir changé lui aussi.
    static func goalSet(defaultMl: Double, todayMl: Double, format: (Double) -> String) -> String {
        let set = format(defaultMl)
        let today = format(todayMl)
        guard set != today else {
            return String(format: String(localized: "Daily goal set to %@.", comment: "Intent result; %@ is an amount"), set)
        }
        return String(format: String(localized: "Daily goal set to %1$@. Today's goal is %2$@.",
                                     comment: "Intent result when today has its own goal; both are amounts"), set, today)
    }

    /// Ce qui est parti, puis le total qui reste.
    static func removed(ml: Double, summary: String, format: (Double) -> String) -> String {
        String(format: String(localized: "Drink removed: %@.", comment: "Undo Last Drink intent result; %@ is the amount removed"),
               format(ml)) + " " + summary
    }
}

// MARK: - Ajouter une quantité

struct LogWaterIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Water"
    static let description = IntentDescription("Adds a drink to today's total in HydroBar.")
    static let openAppWhenRun = false

    @Parameter(title: "Amount")
    var amount: Double

    @Parameter(title: "Unit", default: .milliliters)
    var unit: IntentVolumeUnit

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$amount) \(\.$unit) of water")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let ml = unit.appUnit.toMl(amount)
        guard ml.isFinite, HydrationLimits.single.contains(ml) else {
            throw HydroBarIntentError.amountOutOfRange
        }
        let manager = HydrationManager.shared
        try manager.logWater(ml: ml)
        #if os(iOS)
        TipLedger.noteQuickAdd()
        // Lancée en arrière-plan, l'app peut être suspendue avant l'écriture
        // différée de l'instantané : les widgets resteraient en retard.
        manager.flushPendingWrites()
        #endif
        return .result(value: manager.currentMl, dialog: "\(todaySummary(manager))")
    }
}

// MARK: - Ajouter un preset

struct LogPresetIntent: AppIntent {
    static let title: LocalizedStringResource = "Log a Preset"
    static let description = IntentDescription("Adds one of your HydroBar presets, numbered from 1 as in the app.")
    static let openAppWhenRun = false

    @Parameter(title: "Preset Number", default: 1)
    var preset: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Log preset \(\.$preset)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let manager = HydrationManager.shared
        guard try manager.logPreset(at: preset - 1) != nil else {
            throw HydroBarIntentError.presetNotFound
        }
        #if os(iOS)
        TipLedger.noteQuickAdd()
        // Lancée en arrière-plan, l'app peut être suspendue avant l'écriture
        // différée de l'instantané : les widgets resteraient en retard.
        manager.flushPendingWrites()
        #endif
        return .result(value: manager.currentMl, dialog: "\(todaySummary(manager))")
    }
}

// MARK: - État du jour

struct GetHydrationStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Hydration Status"
    static let description = IntentDescription("Returns how much you have drunk today, in milliliters.")
    static let openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let manager = HydrationManager.shared
        try manager.requireReadableJournal()
        return .result(value: manager.currentMl, dialog: "\(todaySummary(manager))")
    }
}

// MARK: - Annuler

struct UndoLastDrinkIntent: AppIntent {
    static let title: LocalizedStringResource = "Undo Last Drink"
    static let description = IntentDescription("Removes the most recent drink logged today in HydroBar.")
    static let openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let manager = HydrationManager.shared
        try manager.requireWritableJournal()
        // Pas `undo()` : après une suppression, il remettrait une boisson.
        guard let removed = manager.removeLatestDrinkToday() else { throw HydroBarIntentError.nothingToUndo }
        #if os(iOS)
        manager.flushPendingWrites()
        #endif
        let dialog = IntentDialog.removed(ml: removed.amountMl, summary: todaySummary(manager), format: manager.displayValue(for:))
        return .result(dialog: "\(dialog)")
    }
}

// MARK: - Objectif

/// Pas de confirmation, contrairement à `hydrobar://set-goal` : un raccourci
/// est écrit par l'utilisateur lui-même, une URL peut venir de n'importe
/// quelle page web. Les bornes, elles, sont les mêmes.
struct SetDailyGoalIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Daily Goal"
    static let description = IntentDescription("Changes your daily hydration goal in HydroBar.")
    static let openAppWhenRun = false

    @Parameter(title: "Goal")
    var amount: Double

    @Parameter(title: "Unit", default: .milliliters)
    var unit: IntentVolumeUnit

    static var parameterSummary: some ParameterSummary {
        Summary("Set daily goal to \(\.$amount) \(\.$unit)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ml = unit.appUnit.toMl(amount)
        guard ml.isFinite, HydrationLimits.goal.contains(ml) else {
            throw HydroBarIntentError.amountOutOfRange
        }
        let manager = HydrationManager.shared
        try manager.requireReadableJournal()
        manager.targetMl = ml
        #if os(iOS)
        manager.flushPendingWrites()
        #endif
        let dialog = IntentDialog.goalSet(defaultMl: manager.defaultTargetMl, todayMl: manager.targetMl, format: manager.displayValue(for:))
        return .result(dialog: "\(dialog)")
    }
}

// MARK: - Filtre de Concentration

/// Filtre de Concentration : dans Réglages Système › Concentration, chaque mode
/// peut passer les rappels de HydroBar en pastille dans la barre de menu.
///
/// Plus fiable que la synchronisation par `INFocusStatusCenter`, qui demande la
/// capability Communication Notifications et une autorisation dédiée : ici,
/// c'est le système qui appelle l'app à l'activation et à la désactivation.
/// À la désactivation, les paramètres arrivent vides (`nil`) — d'où le
/// paramètre optionnel.
struct HydroBarFocusFilter: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "HydroBar Reminders"
    // Sur iPhone, pas de barre de menu : les rappels se taisent. Le nom de la
    // propriété identifie le réglage déjà posé, il ne change pas.
    #if os(iOS)
    static let description: IntentDescription? = IntentDescription("Silence HydroBar reminders during this Focus.")

    @Parameter(title: "Silence Reminders")
    var remindersAsBadge: Bool?
    #else
    static let description: IntentDescription? = IntentDescription("Show HydroBar reminders as a menu bar badge instead of notifications during this Focus.")

    @Parameter(title: "Reminders as a Badge")
    var remindersAsBadge: Bool?
    #endif

    /// Une Concentration « Travail » programmée sait déjà quand on travaille :
    /// elle peut décider du type de journée.
    @Parameter(title: "Day Type")
    var dayType: IntentDayType?

    var displayRepresentation: DisplayRepresentation {
        #if os(iOS)
        let active: LocalizedStringResource = "Reminders silenced"
        #else
        let active: LocalizedStringResource = "Reminders as a badge"
        #endif
        let reminders = remindersAsBadge == true ? active : "Reminders unchanged"
        switch dayType {
        case .work: return DisplayRepresentation(title: reminders, subtitle: "Work Day")
        case .off: return DisplayRepresentation(title: reminders, subtitle: "Day Off")
        case nil: return DisplayRepresentation(title: reminders)
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // Concentration désactivée : le système rappelle le filtre sans valeur.
        let manager = HydrationManager.shared
        // Réveillée en arrière-plan : l'objectif et le widget qui suivent
        // partent du bon jour et des touches en attente.
        manager.prepareForOutsideAction()
        manager.setFocusFilterQuiet(remindersAsBadge ?? false)
        manager.setFocusDayKind(dayType?.dayKind)
        #if os(iOS)
        // L'objectif du jour a pu changer : le widget le montre tout de suite.
        manager.flushPendingWrites()
        #endif
        return .result()
    }
}

// MARK: - Type de journée

enum IntentDayType: String, AppEnum {
    case work
    case off

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Day Type"

    static let caseDisplayRepresentations: [IntentDayType: DisplayRepresentation] = [
        .work: "Work Day",
        .off: "Day Off",
    ]

    var dayKind: DayKind {
        switch self {
        case .work: return .work
        case .off: return .off
        }
    }
}

/// Pour une automatisation : « jour off » quand le Mac se connecte au Wi-Fi de
/// la maison un jour de semaine, par exemple.
struct SetDayTypeIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Today's Day Type"
    static let description = IntentDescription("Makes today a work day or a day off in HydroBar. Days off use their own hours, reminders and goal.")
    static let openAppWhenRun = false

    @Parameter(title: "Day Type")
    var dayType: IntentDayType

    static var parameterSummary: some ParameterSummary {
        Summary("Make today a \(\.$dayType)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let manager = HydrationManager.shared
        try manager.requireReadableJournal()
        guard manager.dayPlan.enabled else { throw HydroBarIntentError.daysOffDisabled }
        manager.setTodayKind(dayType.dayKind)
        #if os(iOS)
        manager.flushPendingWrites()
        #endif
        return .result(dialog: "\(todaySummary(manager))")
    }
}

// MARK: - Raccourcis proposés

struct HydroBarShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogPresetIntent(),
            phrases: [
                "Log a drink in \(.applicationName)",
                "Add water in \(.applicationName)",
            ],
            shortTitle: "Log a Preset",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: GetHydrationStatusIntent(),
            phrases: [
                "How much have I drunk in \(.applicationName)",
                "\(.applicationName) status",
            ],
            shortTitle: "Hydration Status",
            systemImageName: "chart.bar.fill"
        )
        AppShortcut(
            intent: UndoLastDrinkIntent(),
            phrases: ["Undo last drink in \(.applicationName)"],
            shortTitle: "Undo Last Drink",
            systemImageName: "arrow.uturn.backward"
        )
    }
}
