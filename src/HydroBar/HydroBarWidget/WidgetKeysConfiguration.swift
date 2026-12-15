// WidgetKeysConfiguration.swift
// Target Membership: les deux widgets (dossier HydroBarWidget) ; iPhone seulement
//
// « Modifier le widget » (spec Personnalisation § 6) : l'interrupteur
// « Touches de l'app », puis une quantité et une boisson par bouton, 2 en
// petit format, 4 en moyen. Rien sur l'écran verrouillé. Les boutons
// restent des AddWaterIntent : la file du widget transporte déjà la boisson.

#if os(iOS)
import AppIntents
import WidgetKit

// MARK: - Quantité

/// Une quantité proposée, affichée dans l'unité de l'app. Son identifiant
/// est le volume en ml : stable quand l'unité change.
struct WidgetAmountEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Amount"
    static var defaultQuery = WidgetAmountQuery()

    let id: String
    let ml: Double
    let title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)")
    }

    init(ml: Double, unit: AppUnit) {
        self.id = String(ml)
        self.ml = ml
        self.title = unit.format(ml: ml)
    }
}

struct WidgetAmountQuery: EntityQuery {
    func entities(for identifiers: [WidgetAmountEntity.ID]) async throws -> [WidgetAmountEntity] {
        let unit = Self.unit()
        return identifiers.compactMap(Double.init).filter { $0 > 0 }.map { WidgetAmountEntity(ml: $0, unit: unit) }
    }

    func suggestedEntities() async throws -> [WidgetAmountEntity] {
        let snapshot = AppGroupStore.read()
        let unit = Self.unit(snapshot)
        let appKeys = snapshot.widgetPresets(limit: WidgetKeys.mediumCount).map(\.ml)
        return WidgetKeys.amountChoicesMl(unit: unit, appKeys: appKeys).map { WidgetAmountEntity(ml: $0, unit: unit) }
    }

    private static func unit(_ snapshot: HydrationSnapshot = AppGroupStore.read()) -> AppUnit {
        AppUnit(rawValue: snapshot.unit) ?? .cl
    }
}

// MARK: - Configuration

struct WidgetKeysIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Widget Buttons"
    static var description = IntentDescription("Choose this widget's buttons. An empty field uses the app's key.")

    @Parameter(title: "App's Keys", default: true)
    var usesAppKeys: Bool

    @Parameter(title: "Amount 1") var amount1: WidgetAmountEntity?
    @Parameter(title: "Drink 1") var drink1: DrinkEntity?
    @Parameter(title: "Amount 2") var amount2: WidgetAmountEntity?
    @Parameter(title: "Drink 2") var drink2: DrinkEntity?
    @Parameter(title: "Amount 3") var amount3: WidgetAmountEntity?
    @Parameter(title: "Drink 3") var drink3: DrinkEntity?
    @Parameter(title: "Amount 4") var amount4: WidgetAmountEntity?
    @Parameter(title: "Drink 4") var drink4: DrinkEntity?

    static var parameterSummary: some ParameterSummary {
        Switch(.widgetFamily) {
            Case(.systemSmall) {
                When(\.$usesAppKeys, .equalTo, false) {
                    Summary {
                        \.$usesAppKeys
                        \.$amount1
                        \.$drink1
                        \.$amount2
                        \.$drink2
                    }
                } otherwise: {
                    Summary {
                        \.$usesAppKeys
                    }
                }
            }
            Case(.systemMedium) {
                When(\.$usesAppKeys, .equalTo, false) {
                    Summary {
                        \.$usesAppKeys
                        \.$amount1
                        \.$drink1
                        \.$amount2
                        \.$drink2
                        \.$amount3
                        \.$drink3
                        \.$amount4
                        \.$drink4
                    }
                } otherwise: {
                    Summary {
                        \.$usesAppKeys
                    }
                }
            }
            // Écran verrouillé : rien à régler.
            DefaultCase {
                Summary("HydroBar")
            }
        }
    }

    /// Les choix, rang par rang ; vide quand le widget suit les touches de l'app.
    var choices: [WidgetKeyChoice] {
        guard !usesAppKeys else { return [] }
        let amounts = [amount1, amount2, amount3, amount4]
        let drinks = [drink1, drink2, drink3, drink4]
        return zip(amounts, drinks).map { WidgetKeyChoice(ml: $0?.ml, drinkID: $1?.id) }
    }

    /// Nombre de boutons d'une taille ; 0 sur l'écran verrouillé.
    static func keyCount(for family: WidgetFamily) -> Int {
        switch family {
        case .systemSmall: WidgetKeys.smallCount
        case .systemMedium: WidgetKeys.mediumCount
        default: 0
        }
    }
}

// MARK: - Chronologie

/// Comme `HydroBarTimelineProvider` (maintenant, puis minuit), avec les
/// boutons résolus pour la taille et la configuration du widget.
struct HydroBarKeysProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> HydrationEntry {
        HydrationEntry(date: Date(), snapshot: .placeholder)
    }

    func snapshot(for configuration: WidgetKeysIntent, in context: Context) async -> HydrationEntry {
        let now = Date()
        return entry(at: now, snapshot: AppGroupStore.read().asOf(now), configuration, family: context.family)
    }

    func timeline(for configuration: WidgetKeysIntent, in context: Context) async -> Timeline<HydrationEntry> {
        let now = Date()
        let snapshot = AppGroupStore.read()
        var entries = [entry(at: now, snapshot: snapshot.asOf(now), configuration, family: context.family)]
        let calendar = Calendar.current
        guard let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else {
            return Timeline(entries: entries, policy: .never)
        }
        entries.append(entry(at: midnight, snapshot: snapshot.asOf(midnight), configuration, family: context.family))
        return Timeline(entries: entries, policy: .after(midnight))
    }

    private func entry(at date: Date, snapshot: HydrationSnapshot, _ configuration: WidgetKeysIntent,
                       family: WidgetFamily) -> HydrationEntry {
        let count = WidgetKeysIntent.keyCount(for: family)
        let keys = count > 0 ? WidgetKeys.resolve(configuration.choices, snapshot: snapshot, count: count) : nil
        return HydrationEntry(date: date, snapshot: snapshot, keys: keys)
    }
}
#endif
