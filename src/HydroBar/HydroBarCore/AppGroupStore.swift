// AppGroupStore.swift
// Code partagé : compilé par l'app Mac (via le dossier HydroBarCore) et par le widget
// (référence explicite dans le pbxproj). Foundation seulement.

import Foundation

// MARK: - Pourcentage

/// Le pourcentage affiché, le même partout : tronqué, pour ne pas annoncer
/// 100 % à un verre de l'objectif.
enum ProgressPercent {
    static func whole(_ ratio: Double) -> Int {
        Int(min(points(ratio), 9_999).rounded(.down))
    }

    /// Avant troncature, avec la tolérance de `whole` et de `GoalReach` :
    /// 0,29 × 100 vaut 28,999… en virgule flottante.
    fileprivate static func points(_ ratio: Double) -> Double {
        guard ratio.isFinite, ratio > 0 else { return 0 }
        return ratio * 100 + 1e-6
    }

    /// Dans une phrase et pour VoiceOver : écrit selon la langue. Les anneaux
    /// et la barre de menu gardent la forme compacte « 62% ».
    static func localized(_ ratio: Double, locale: Locale = .current) -> String {
        (Double(whole(ratio)) / 100).formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }
}

/// « Objectif atteint », le même partout : exactement quand le pourcentage
/// affiché dit 100. Dix verres de 8 oz pour 80 oz tombent 4,5e-13 ml en
/// dessous ; un vrai millilitre de moins ne passe pas. Un objectif nul n'est
/// jamais atteint.
enum GoalReach {
    /// Part de l'objectif qui rend un jour régulier (`StreakEngine`).
    static let regularShare = 0.5

    static func isReached(amountMl: Double, goalMl: Double, share: Double = 1) -> Bool {
        goalMl > 0 && isReached(ratio: amountMl / goalMl, share: share)
    }

    static func isReached(ratio: Double, share: Double = 1) -> Bool {
        ProgressPercent.points(ratio) >= share * 100
    }
}

// MARK: - Unités

/// Unité d'affichage. Le stockage interne est **toujours** en millilitres ;
/// l'unité ne concerne que l'affichage et la saisie.
///
/// Définie ici, dans le seul fichier compilé à la fois par l'app et par le widget,
/// pour qu'il n'existe qu'**une** conversion et **un** formatage. Avant, quatre
/// implémentations coexistaient et divergeaient : l'once valait 29,57 ml dans
/// l'app et 29,5735 ml dans le widget, les litres n'avaient pas le même nombre de
/// décimales, les statistiques ignoraient l'unité choisie au-delà d'un litre, et
/// aucune ne respectait le séparateur décimal de la locale.
enum AppUnit: String, CaseIterable, Codable {
    case ml = "ml"
    case cl = "cl"
    case liter = "L"
    /// Once liquide US. La valeur brute `"oz"` est conservée telle quelle pour que
    /// les préférences déjà enregistrées restent valides.
    case oz = "oz"
    /// Once liquide britannique, environ 4 % plus petite que l'once US.
    case ozUK = "oz UK"

    /// Millilitres par unité — valeurs exactes par définition légale.
    var millilitersPerUnit: Double {
        switch self {
        case .ml:    return 1
        case .cl:    return 10
        case .liter: return 1000
        case .oz:    return 29.5735295625
        case .ozUK:  return 28.4130625
        }
    }

    func toMl(_ value: Double) -> Double {
        value * millilitersPerUnit
    }

    func fromMl(_ ml: Double) -> Double {
        ml / millilitersPerUnit
    }

    /// Suffixe affiché après une quantité. Les deux onces partagent « oz » :
    /// l'utilisateur a choisi la sienne, seul le sélecteur a besoin de les distinguer.
    var symbol: String {
        switch self {
        case .ml:         return "ml"
        case .cl:         return "cl"
        case .liter:      return "L"
        case .oz, .ozUK:  return "oz"
        }
    }

    /// Libellé du sélecteur d'unité dans les réglages.
    var pickerLabel: String {
        switch self {
        case .ml:    return "ml"
        case .cl:    return "cl"
        case .liter: return "L"
        case .oz:    return "US oz"
        case .ozUK:  return "UK oz"
        }
    }

    private func fractionDigits(for value: Double) -> ClosedRange<Int> {
        switch self {
        case .ml:         return 0...0
        case .cl:         return 0...1
        case .liter:      return value < 1 ? 0...2 : 0...1
        case .oz, .ozUK:  return 0...1
        }
    }

    /// Décimales proposées dans un champ de saisie. Plus large qu'à l'affichage
    /// pour les litres : un objectif de 1,25 L doit se relire tel quel.
    var inputFractionDigits: ClosedRange<Int> {
        switch self {
        case .ml:         return 0...0
        case .cl:         return 0...1
        case .liter:      return 0...2
        case .oz, .ozUK:  return 0...1
        }
    }

    /// Nombre seul, formaté selon la locale (« 1,5 » en français, « 1.5 » en anglais).
    func formattedNumber(ml: Double, locale: Locale = .current) -> String {
        let value = fromMl(ml)
        return value.formatted(
            .number
                .precision(.fractionLength(fractionDigits(for: value)))
                .locale(locale)
        )
    }

    /// Quantité avec son unité : « 25 cl », « 1,5 L », « 8.5 oz ».
    func format(ml: Double, locale: Locale = .current) -> String {
        "\(formattedNumber(ml: ml, locale: locale)) \(symbol)"
    }
}

// MARK: - Shared Snapshot Structs
// These are minimal Codable value types — no dependency on HydrationManager or AppKit.
// The widget reads these; HydrationManager writes them.

/// La série telle que le widget l'affiche. Absente quand l'utilisateur a
/// masqué la série, ou qu'il n'y a rien à montrer.
struct StreakSnapshot: Codable, Equatable {
    let current: Int
    let todayRegular: Bool
    let paused: Bool
    /// Quand l'app a calculé la série. Absent des anciens instantanés.
    var computedOn: Date?

    /// Après une touche du widget : passé la moitié de l'objectif, le jour est
    /// régulier et compte un de plus, comme `StreakEngine` le fera. Seulement
    /// si l'app a calculé la série aujourd'hui : dans un instantané d'hier, ni
    /// la grâce de la veille ni l'objectif du jour ne sont connus. Une pause
    /// n'y change rien : la moitié atteinte, l'app compte le jour.
    func afterTap(totalMl: Double, goalMl: Double, now: Date, calendar: Calendar) -> StreakSnapshot {
        guard !todayRegular, let computedOn, calendar.isDate(computedOn, inSameDayAs: now),
              GoalReach.isReached(amountMl: totalMl, goalMl: goalMl, share: GoalReach.regularShare)
        else { return self }
        return StreakSnapshot(current: current + 1, todayRegular: true, paused: false, computedOn: computedOn)
    }
}

struct HydrationSnapshot: Codable {
    let currentMl: Double
    let targetMl: Double
    let unit: String          // AppUnit.rawValue — String pour rester décodable par les anciens snapshots
    let lastUpdated: Date
    let weekHistory: [HistoryEntrySnapshot]
    /// Presets de l'utilisateur. Optionnel : absent des instantanés écrits avant
    /// son ajout, qui doivent rester décodables. Le widget affichait jusqu'ici
    /// trois valeurs codées en dur, quels que soient les presets de l'app.
    var presetsMl: [Double]?
    /// Touches typées, dans l'ordre de l'app. Absent des instantanés d'avant
    /// les boissons : `widgetPresets` retombe alors sur `presetsMl`.
    var presets: [SnapshotPreset]?
    /// Boissons proposées à Raccourcis : les visibles, et celles des touches.
    var drinks: [SnapshotDrink]?
    /// Série calme. Optionnelle : les instantanés plus anciens n'en ont pas.
    var streak: StreakSnapshot?
    /// Objectifs prévus des 7 jours suivants, sans bonus, par jour (`yyyy-MM-dd`,
    /// comme `DayKey`). Absent des anciens instantanés.
    var goalsAhead: [String: Double]?
    /// Thème de l'anneau effectif (`RingTheme.rawValue`). Optionnel : absent des
    /// anciens instantanés ; nil veut dire Océan.
    var ringTheme: String?
    /// Part de `currentMl` seulement estimée : les boissons que le widget ne
    /// connaît pas, comptées à 100 %. La série ne s'y fie pas. L'app ne
    /// l'écrit qu'avec les touches encore en attente (`counting`).
    var estimatedMl: Double?

    var progress: Double { min(currentMl / max(targetMl, 1.0), 1.0) }
    var rawProgress: Double { currentMl / max(targetMl, 1.0) }

    static let defaultPresetsMl: [Double] = [200, 500, 750]

    /// Les trois boutons du widget.
    var widgetPresetsMl: [Double] {
        let stored = (presetsMl ?? []).filter { $0 > 0 }
        return stored.isEmpty ? Self.defaultPresetsMl : Array(stored.prefix(3))
    }

    /// Les trois touches du widget Mac et du Centre de contrôle, avec leur boisson.
    var widgetPresets: [SnapshotPreset] { widgetPresets(limit: 3) }

    /// Les `limit` premières touches de l'app (spec Personnalisation § 6) :
    /// les touches typées, sinon les anciens volumes, sinon les valeurs par défaut.
    func widgetPresets(limit: Int) -> [SnapshotPreset] {
        let typed = (presets ?? []).filter { $0.ml > 0 }
        let volumes = (presetsMl ?? []).filter { $0 > 0 }
        let keys = typed.isEmpty ? (volumes.isEmpty ? Self.defaultPresetsMl : volumes).map(SnapshotPreset.water) : typed
        return Array(keys.prefix(max(limit, 0)))
    }

    /// L'instantané tel qu'il doit s'afficher à `date`. Passé minuit, le total
    /// enregistré appartient à la veille : le jour repart de zéro, même si l'app
    /// n'a pas encore tourné pour écrire un nouvel instantané.
    func asOf(_ date: Date, calendar: Calendar = .current) -> HydrationSnapshot {
        guard !calendar.isDate(lastUpdated, inSameDayAs: date) else { return self }
        return HydrationSnapshot(
            currentMl: 0, targetMl: goal(on: date, calendar: calendar), unit: unit, lastUpdated: lastUpdated,
            weekHistory: weekHistory, presetsMl: presetsMl, presets: presets, drinks: drinks,
            // Hier régulier reste dans la série ; aujourd'hui recommence en cours.
            streak: streak.map { StreakSnapshot(current: $0.current, todayRegular: false, paused: $0.paused, computedOn: $0.computedOn) },
            goalsAhead: goalsAhead, ringTheme: ringTheme
        )
    }

    /// L'objectif d'un jour où l'app n'a pas encore tourné ; non prévu, le dernier connu.
    private func goal(on date: Date, calendar: Calendar) -> Double {
        goalsAhead?[date.formatted(Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day())] ?? targetMl
    }

    /// Même borne que l'app (`HydrationLimits.single`), que le widget ne
    /// compile pas (vérifié par un test).
    static let maxTapMl: Double = 5_000

    /// L'instantané après une touche du widget, en attendant que l'app note la
    /// prise : total et case du jour avancent ensemble. `nil` : quantité refusée.
    func adding(ml: Double, drinkID: String?, now: Date, calendar: Calendar = .current) -> HydrationSnapshot? {
        guard ml.isFinite, ml > 0, ml <= Self.maxTapMl else { return nil }
        // Un verre ajouté après minuit ne s'additionne pas au total d'hier.
        let base = asOf(now, calendar: calendar)
        // L'anneau montre la part comptée, comme l'app. Inconnue du widget,
        // une boisson compte à 100 %, mais ne rend pas le jour régulier.
        let isWater = drinkID == nil || drinkID == SnapshotPreset.waterID
        let factor = isWater ? 1 : drinks?.first { $0.id == drinkID }?.factor
        let total = base.currentMl + ml * (factor ?? 1)
        let estimated = (base.estimatedMl ?? 0) + (factor == nil ? ml : 0)
        var week = weekHistory.filter { !calendar.isDate($0.date, inSameDayAs: now) }
        week.append(HistoryEntrySnapshot(date: calendar.startOfDay(for: now), amountMl: total, targetMl: base.targetMl))
        return HydrationSnapshot(currentMl: total, targetMl: base.targetMl, unit: unit, lastUpdated: now,
                                 weekHistory: Array(week.suffix(7)), presetsMl: presetsMl, presets: presets,
                                 drinks: drinks,
                                 streak: base.streak?.afterTap(totalMl: total - estimated, goalMl: base.targetMl, now: now, calendar: calendar),
                                 goalsAhead: goalsAhead, ringTheme: ringTheme, estimatedMl: estimated > 0 ? estimated : nil)
    }

    /// L'instantané de l'app, avec les touches du jour qui sont encore dans la
    /// file, donc pas dans son journal : le widget les a déjà comptées, elles
    /// ne disparaissent pas. Un niveau de gourde n'est pas une quantité.
    func counting(_ waiting: [PendingDrink], now: Date, calendar: Calendar = .current) -> HydrationSnapshot {
        var counted = self
        for drink in waiting where drink.bottle == nil && calendar.isDate(min(drink.date, now), inSameDayAs: now) {
            counted = counted.adding(ml: drink.amountMl, drinkID: drink.drinkID, now: now, calendar: calendar) ?? counted
        }
        return counted
    }

    // Placeholder for widget gallery preview
    static let placeholder = HydrationSnapshot(
        currentMl: 1200,
        targetMl: 2000,
        unit: "cl",
        lastUpdated: Date(),
        weekHistory: []
    )
}

/// Raccourcis peut donner n'importe quelle quantité à l'intent du widget : le
/// refus se dit, avec le texte de l'app, dans le catalogue du widget.
enum WidgetTapError: Error, CustomLocalizedStringResourceConvertible {
    case amountOutOfRange

    /// Traduite avant de partir : Raccourcis n'a pas nos textes.
    var localizedStringResource: LocalizedStringResource { "\(String(localized: "Invalid or out-of-range amount."))" }
}

struct HistoryEntrySnapshot: Codable {
    let date: Date
    let amountMl: Double
    let targetMl: Double
    var isComplete: Bool { GoalReach.isReached(amountMl: amountMl, goalMl: targetMl) }
}

/// Une boisson telle que le widget l'affiche. Ce fichier est compilé seul dans
/// les widgets : il ne connaît ni `DrinkKind` ni `DrinkPalette`, d'où la
/// teinte en RGB et le nom déjà traduit.
struct SnapshotDrink: Codable, Equatable {
    let id: String
    let name: String
    let symbol: String
    let tintHex: UInt32
    let factor: Double
}

extension SnapshotDrink {
    /// Une boisson par identifiant demandé, dans l'ordre. Absente de
    /// l'instantané (masquée, archivée, instantané ancien), elle garde son
    /// identifiant : l'app la résout alors (inconnue : eau ; archivée : sa part).
    static func lookup(_ ids: [String], in drinks: [SnapshotDrink]?) -> [SnapshotDrink] {
        ids.map { id in
            drinks?.first { $0.id == id }
                ?? SnapshotDrink(id: id, name: String(localized: "Drink", comment: "Shortcuts parameter: the drink type"),
                                 symbol: "drop.fill", tintHex: 0x0a84ff, factor: 1)
        }
    }
}

/// Une touche du widget : volume et boisson.
struct SnapshotPreset: Codable, Equatable {
    /// Même valeur que `DrinkCatalog.waterID` (vérifié par un test).
    static let waterID = "water"

    let ml: Double
    let drinkID: String
    let name: String
    let symbol: String
    let tintHex: UInt32
    let factor: Double

    var isWater: Bool { drinkID == Self.waterID }

    static func water(_ ml: Double) -> SnapshotPreset {
        SnapshotPreset(ml: ml, drinkID: waterID, name: "", symbol: "drop.fill", tintHex: 0x0a84ff, factor: 1)
    }
}

// MARK: - Boutons du widget configurable (spec Personnalisation § 6)

/// Le réglage d'un bouton dans « Modifier le widget » (iPhone). Un champ
/// vide reprend celui de la touche de l'app au même rang.
struct WidgetKeyChoice: Equatable {
    var ml: Double?
    var drinkID: String?
}

enum WidgetKeys {
    /// Identifiants de WidgetKit : le widget se déclare avec, l'app le recharge avec.
    static let widgetKind = "HydroBarWidget"
    static let controlKind = "com.adxcool.HydroBar.AddWaterControl"

    /// Boutons par taille : une seule rangée, la place du libellé de série
    /// (branche gamification) reste libre.
    static let smallCount = 2
    static let mediumCount = 4

    /// Les boutons du widget, rang par rang. Un rang sans quantité choisie
    /// ni touche de l'app n'a pas de bouton. Une boisson inconnue du widget
    /// garde son identifiant : l'app la résout (inconnue : l'eau).
    static func resolve(_ choices: [WidgetKeyChoice], snapshot: HydrationSnapshot, count: Int) -> [SnapshotPreset] {
        let appKeys = snapshot.widgetPresets(limit: count)
        return (0..<max(count, 0)).compactMap { index in
            let choice = choices.indices.contains(index) ? choices[index] : WidgetKeyChoice()
            let appKey = appKeys.indices.contains(index) ? appKeys[index] : nil
            let chosenMl = choice.ml.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
            guard let ml = chosenMl ?? appKey?.ml else { return nil }
            guard let drinkID = choice.drinkID else {
                guard let appKey else { return .water(ml) }
                return SnapshotPreset(ml: ml, drinkID: appKey.drinkID, name: appKey.name, symbol: appKey.symbol,
                                      tintHex: appKey.tintHex, factor: appKey.factor)
            }
            guard drinkID != SnapshotPreset.waterID,
                  let drink = SnapshotDrink.lookup([drinkID], in: snapshot.drinks).first else { return .water(ml) }
            return SnapshotPreset(ml: ml, drinkID: drink.id, name: drink.name, symbol: drink.symbol,
                                  tintHex: drink.tintHex, factor: drink.factor)
        }
    }

    /// Quantités proposées : 10 cl à 1 L (ml, cl, L) ou 4 à 32 oz, plus les
    /// volumes des touches de l'app (gardés exacts), triés, sans doublon au
    /// millilitre près.
    static func amountChoicesMl(unit: AppUnit, appKeys: [Double]) -> [Double] {
        let base: [Double] = unit == .oz || unit == .ozUK
            ? [4, 6, 8, 10, 12, 16, 20, 24, 32].map(unit.toMl)
            : [100, 150, 200, 250, 330, 400, 500, 750, 1_000]
        var seen = Set<Int>()
        var result: [Double] = []
        for ml in appKeys + base where ml.isFinite && ml > 0 && seen.insert(Int(ml.rounded())).inserted {
            result.append(ml)
        }
        return result.sorted()
    }
}

// MARK: - App Group Store

struct AppGroupStore {
    static let suiteName = "group.com.adxcool.HydroBar"

    private static var defaults: UserDefaults {
        // Retomber en silence sur .standard masquerait un App Group mal configuré :
        // l'app et le widget écriraient chacun de leur côté sans jamais se voir.
        guard let shared = UserDefaults(suiteName: suiteName) else {
            assertionFailure("App Group \(suiteName) inaccessible — vérifier les entitlements")
            return .standard
        }
        return shared
    }

    // MARK: - Keys
    private enum Key {
        static let snapshot = "widget_snapshot_v1"
    }

    // MARK: - Notification widget → app

    /// Notification Darwin postée par le widget après un ajout. L'app
    /// observait `UserDefaults.didChangeNotification`, qui n'est jamais émise
    /// pour une écriture faite par un autre processus — et l'observateur visait
    /// en plus une instance de UserDefaults distincte de celle qui écrit. Un
    /// verre ajouté depuis le widget n'était donc pris en compte qu'au lancement
    /// suivant de l'app, et l'instantané suivant de l'app l'effaçait du widget.
    static let widgetDidAddWaterNotification = "\(suiteName).widgetDidAddWater"

    static func postWidgetDidAddWater() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(widgetDidAddWaterNotification as CFString),
            nil, nil, true
        )
    }

    // MARK: - Write (called by main app only)
    /// Atomically writes the complete hydration snapshot to the shared container.
    /// Called from HydrationManager.syncToAppGroup() after every state mutation.
    static func write(_ snapshot: HydrationSnapshot) {
        guard let encoded = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(encoded, forKey: Key.snapshot)
    }

    // MARK: - Prises en attente (widget → app)

    /// Note une prise ajoutée depuis le widget ou le Centre de contrôle, avec
    /// l'heure du tap. L'app l'appliquera à cette heure-là, même plus tard.
    static func addPendingDrink(_ ml: Double, drinkID: String? = nil, at date: Date = Date()) {
        PendingDrinkQueue(defaults: defaults).enqueue(PendingDrink(date: date, amountMl: ml, drinkID: drinkID))
    }

    /// La file du conteneur partagé. L'app la vide, dans l'ordre des taps,
    /// par `HydrationStore.applyPending(_:from:goalOn:)`.
    static var pendingDrinks: PendingDrinkQueue { PendingDrinkQueue(defaults: defaults) }

    // MARK: - Read (called by widget TimelineProvider)
    /// Returns the latest snapshot written by the main app.
    /// Returns HydrationSnapshot.placeholder if no data has been written yet.
    static func read() -> HydrationSnapshot {
        guard let data = defaults.data(forKey: Key.snapshot),
              let snapshot = try? JSONDecoder().decode(HydrationSnapshot.self, from: data)
        else {
            return .placeholder
        }
        return snapshot
    }
}

// MARK: - Prises en attente

/// Prise ajoutée depuis un widget ou le Centre de contrôle, que l'app n'a pas
/// encore appliquée. Sur iPhone, l'app ne la lit qu'au retour au premier plan
/// ou au rafraîchissement de fond suivant, parfois des heures après : la prise
/// garde donc l'heure du tap, sans quoi un verre bu à 23 h 30 et lu à 8 h
/// tomberait sur le mauvais jour.
struct PendingDrink: Equatable {
    /// Identifiant du tap, donné par la file ; la prise du journal le garde.
    /// `nil` hors de la file, et pour une entrée dont la clé n'en porte pas.
    fileprivate(set) var id: UUID?
    let date: Date
    let amountMl: Double
    /// Boisson de la touche, `nil` pour l'eau.
    let drinkID: String?
    /// Numéro de la gourde du jour : `amountMl` est alors le niveau atteint
    /// dans cette gourde, pas la prise. Ce qui manquait pour l'atteindre se
    /// calcule avec le journal (`HydrationStore.addPending`). Seule l'app
    /// l'écrit, quand son journal est illisible.
    let bottle: Int?
    /// Contenance de cette gourde : le journal relu peut la trouver finie, le
    /// niveau vaut alors pour la suivante. `nil` : entrée d'avant ce champ.
    let bottleCapacityMl: Double?

    /// Valeur stockée : `[date en secondes depuis 2001, ml]` pour l'eau,
    /// `[date, ml, drinkID]` pour une autre boisson et `[date, ml, "", gourde,
    /// contenance]` pour un niveau de gourde (quatre valeurs avant la
    /// contenance). Un tableau de deux nombres, écrit par un widget d'avant
    /// les boissons, reste lu comme de l'eau.
    var storedValue: [Any] {
        let base: [Any] = [date.timeIntervalSinceReferenceDate, amountMl]
        if let bottle { return base + [drinkID ?? "", bottle] + (bottleCapacityMl.map { [$0] } ?? []) }
        return drinkID.map { base + [$0] } ?? base
    }

    init(date: Date, amountMl: Double, drinkID: String? = nil, bottle: Int? = nil, bottleCapacityMl: Double? = nil) {
        self.date = date
        self.amountMl = amountMl
        self.drinkID = drinkID
        self.bottle = bottle
        self.bottleCapacityMl = bottleCapacityMl
    }

    /// `nil` pour une valeur illisible ou une quantité invalide.
    init?(storedValue: Any?) {
        guard let values = storedValue as? [Any], (2...5).contains(values.count),
              let time = (values[0] as? NSNumber)?.doubleValue,
              let ml = (values[1] as? NSNumber)?.doubleValue,
              time.isFinite, ml.isFinite, ml > 0
        else { return nil }
        var drinkID: String?
        if values.count >= 3 {
            // Illisible ou vide : de l'eau, la quantité n'est pas perdue.
            if let id = values[2] as? String, !id.isEmpty { drinkID = id }
        }
        self.init(date: Date(timeIntervalSinceReferenceDate: time), amountMl: ml, drinkID: drinkID,
                  bottle: values.count >= 4 ? (values[3] as? NSNumber)?.intValue : nil,
                  bottleCapacityMl: values.count == 5 ? (values[4] as? NSNumber)?.doubleValue : nil)
    }
}

/// File des prises en attente, une clé par tap (`préfixe + UUID`). L'ancien
/// delta unique se lisait, s'additionnait et se réécrivait depuis deux
/// processus (widget et app) : un tap tombé entre la lecture et l'écriture de
/// l'autre était perdu. Ici, le widget n'écrit que des clés neuves et l'app
/// ne retire que celles qu'elle a lues, une fois écrites au journal.
struct PendingDrinkQueue {
    static let keyPrefix = "widget_pending_drink."
    /// Total sans date écrit par les widgets d'avant l'horodatage.
    static let legacyDeltaKey = "widget_pending_delta_ml"

    let defaults: UserDefaults

    /// La file, sans rien en retirer.
    var waiting: [PendingDrink] {
        defaults.dictionaryRepresentation()
            .filter { $0.key.hasPrefix(Self.keyPrefix) }
            .compactMap(Self.drink)
            .sorted { $0.date < $1.date }
    }

    func enqueue(_ drink: PendingDrink) {
        defaults.set(drink.storedValue, forKey: Self.key(for: UUID()))
    }

    /// À appeler une fois la prise au journal.
    func remove(id: UUID) {
        defaults.removeObject(forKey: Self.key(for: id))
    }

    private static func key(for id: UUID) -> String { keyPrefix + id.uuidString }

    /// `nil` pour une valeur illisible. Une clé que `remove(id:)` ne
    /// retrouverait pas à l'identique ne donne pas d'identifiant.
    private static func drink(key: String, value: Any) -> PendingDrink? {
        guard var drink = PendingDrink(storedValue: value) else { return nil }
        drink.id = UUID(uuidString: String(key.dropFirst(keyPrefix.count))).flatMap { self.key(for: $0) == key ? $0 : nil }
        return drink
    }

    /// Retire et renvoie les prises en attente, de la plus ancienne à la plus
    /// récente. Une entrée illisible est retirée aussi, pour ne pas revenir à
    /// chaque lecture. L'ancien delta, s'il existe, devient une prise à `now`.
    /// Un arrêt avant l'écriture du journal les perd : l'app ne s'en sert que
    /// pour les entrées sans identifiant (`HydrationStore.waitingDrinks`).
    /// - Parameter keeping: les prises à laisser dans la file, sans y toucher.
    func consume(now: Date = Date(), keeping: (PendingDrink) -> Bool = { _ in false }) -> [PendingDrink] {
        var drinks: [PendingDrink] = []
        for (key, value) in defaults.dictionaryRepresentation() where key.hasPrefix(Self.keyPrefix) {
            let drink = Self.drink(key: key, value: value)
            if let drink, keeping(drink) { continue }
            defaults.removeObject(forKey: key)
            if let drink { drinks.append(drink) }
        }
        if defaults.object(forKey: Self.legacyDeltaKey) != nil {
            let legacy = defaults.double(forKey: Self.legacyDeltaKey)
            defaults.removeObject(forKey: Self.legacyDeltaKey)
            if legacy > 0, legacy.isFinite { drinks.append(PendingDrink(date: now, amountMl: legacy)) }
        }
        return drinks.sorted { $0.date < $1.date }
    }
}
