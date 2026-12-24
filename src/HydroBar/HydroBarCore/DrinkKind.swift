//
//  DrinkKind.swift
//  HydroBar
//
//  Types de boissons (spec § 3) : un café de 250 ml compte pour 200 ml. Le
//  coefficient est copié dans la prise au moment de la saisie (IntakeEvent),
//  si bien que modifier une boisson ne réécrit jamais l'historique.
//
//  Pur : pas de SwiftUI. Les vues convertissent les teintes (`Color(drinkTint:)`).
//

import Foundation

/// Teinte d'une boisson, en RGB `0xRRGGBB`.
struct DrinkTint: Hashable {
    let hex: UInt32

    var red: Double { Double((hex >> 16) & 0xff) / 255 }
    var green: Double { Double((hex >> 8) & 0xff) / 255 }
    var blue: Double { Double(hex & 0xff) / 255 }

    // MARK: Lisibilité

    /// Luminance relative WCAG, de 0 (noir) à 1 (blanc).
    var relativeLuminance: Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.039_28 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// Rapport de contraste WCAG, de 1 à 21, dans un sens comme dans l'autre.
    func contrastRatio(with other: DrinkTint) -> Double {
        let (light, dark) = (max(relativeLuminance, other.relativeLuminance),
                             min(relativeLuminance, other.relativeLuminance))
        return (light + 0.05) / (dark + 0.05)
    }

    /// Chaque canal multiplié par `factor` (0 à 1) : la même teinte, plus sombre.
    func scaled(by factor: Double) -> DrinkTint {
        let factor = min(max(factor, 0), 1)
        func channel(_ shift: UInt32) -> UInt32 {
            UInt32((Double((hex >> shift) & 0xff) * factor).rounded())
        }
        return DrinkTint(hex: channel(16) << 16 | channel(8) << 8 | channel(0))
    }

    /// Disque des pastilles de l'iPhone, sous un glyphe blanc : la teinte
    /// assombrie, contraste d'au moins 4 avec le blanc pour toute la palette.
    var badgeDisc: DrinkTint { scaled(by: 0.55) }

    /// L'icône teintée sur un fond clair (thème clair) : assombrie par pas de
    /// 5 % jusqu'à un contraste de 3 avec le blanc (objet graphique, WCAG).
    var legibleOnLight: DrinkTint { legible(on: DrinkTint(hex: 0xffffff)) }

    /// La même règle sur un autre fond clair (la feutrine crème).
    func legible(on background: DrinkTint) -> DrinkTint {
        var factor = 1.0
        var tint = self
        while tint.contrastRatio(with: background) < 3, factor > 0 {
            factor -= 0.05
            tint = scaled(by: factor)
        }
        return tint
    }
}

/// Dix teintes nommées. Une boisson stocke un index, jamais une couleur : les
/// index sont donc stables, on n'en retire ni n'en réordonne aucun.
///
/// Le vert est réservé à l'objectif atteint : la sauge est désaturée et
/// aucune teinte n'est `Brand.goal` ni `Brand.goalLight`.
enum DrinkPalette {
    static let water = 0, waterLight = 1, amber = 2, brown = 3, cream = 4
    static let orange = 5, red = 6, sage = 7, violet = 8, pink = 9

    static let tints: [DrinkTint] = [
        DrinkTint(hex: 0x0a84ff),   // eau (Brand.water)
        DrinkTint(hex: 0x64d2ff),   // eau claire (Brand.waterLight)
        DrinkTint(hex: 0xd9a441),   // ambre
        DrinkTint(hex: 0xa9744f),   // brun
        DrinkTint(hex: 0xefe3c8),   // crème
        DrinkTint(hex: 0xff9f0a),   // orange
        DrinkTint(hex: 0xff453a),   // rouge
        DrinkTint(hex: 0x8fa98a),   // vert sauge, désaturé
        DrinkTint(hex: 0xbf5af2),   // violet
        DrinkTint(hex: 0xff6fa8),   // rose
    ]

    /// Un index inconnu (donnée d'une version plus récente) prend la teinte de l'eau.
    static func tint(at index: Int) -> DrinkTint {
        tints.indices.contains(index) ? tints[index] : tints[water]
    }

    /// La même teinte sur une carte de feutrine : l'eau prend le bleu du feutre, et le jour,
    /// une teinte pâle s'assombrit jusqu'à se lire, et toutes prennent un peu de l'encre.
    static func felt(at index: Int, in palette: FeltPalette) -> FeltTone {
        let tint = tint(at: index)
        if tint == tints[water] { return palette.barWater }
        if palette.isNight { return FeltTone(tint.hex) }
        return FeltTone(tint.legible(on: DrinkTint(hex: palette.card.hex)).hex).mixed(with: palette.ink, by: 0.12)
    }
}

/// Une boisson. Les 8 boissons intégrées ont un identifiant stable et jamais
/// traduit ; une boisson perso a un UUID.
struct DrinkKind: Codable, Identifiable, Hashable {
    let id: String
    /// Nom saisi (boisson perso) ; pour une boisson intégrée, le nom anglais,
    /// qui n'est jamais affiché tel quel (`DrinkCatalog.displayName`).
    var name: String
    var symbol: String
    /// Index dans `DrinkPalette`.
    var tint: Int
    /// Part comptée : de 0 à 1,2, par pas de 0,05.
    var factor: Double
    /// « Supprimer » archive : la boisson quitte les sélecteurs, les prises
    /// passées gardent son nom et son icône.
    var archived: Bool
    var modifiedAt: Date
    /// Caféine, sucre, alcool (`DrinkTraits`) : fixes pour une intégrée,
    /// choisis dans l'éditeur pour une perso. Absents des fichiers et des
    /// fiches d'avant les défis « sans X » : aucun trait.
    var traits: DrinkTraits = []

    var isBuiltIn: Bool { DrinkCatalog.builtInIDs.contains(id) }
}

enum DrinkCatalog {
    static let waterID = "water"
    static let factorRange: ClosedRange<Double> = 0...1.2
    static let factorStep = 0.05
    static let maxNameLength = 30
    /// Les boissons intégrées ne changent pas et ne se synchronisent pas.
    private static let builtInDate = Date(timeIntervalSince1970: 0)

    static let builtIns: [DrinkKind] = [
        builtIn("water", "Water", "drop.fill", DrinkPalette.water, 1.0),
        builtIn("sparkling", "Sparkling Water", "bubbles.and.sparkles.fill", DrinkPalette.waterLight, 1.0),
        builtIn("tea", "Tea / Herbal Tea", "cup.and.saucer.fill", DrinkPalette.amber, 0.9),
        builtIn("coffee", "Coffee", "mug.fill", DrinkPalette.brown, 0.8),
        // `carton.fill` (spec) n'existe sur aucune des deux plateformes.
        builtIn("milk", "Milk", "drop.halffull", DrinkPalette.cream, 0.9),
        builtIn("juice", "Juice", "waterbottle.fill", DrinkPalette.orange, 0.8),
        builtIn("soda", "Soda", "takeoutbag.and.cup.and.straw.fill", DrinkPalette.red, 0.6),
        builtIn("soup", "Soup / Broth", "fork.knife", DrinkPalette.sage, 0.9),
    ]

    static let builtInIDs: Set<String> = Set(builtIns.map(\.id))

    static var water: DrinkKind { builtIns[0] }

    /// Symboles proposés pour une boisson perso, tous vérifiés sur iOS 18 et
    /// macOS 15 (test `everySymbolShipsWithIOS18AndMacOS15`).
    static let customSymbols: [String] = [
        "drop.fill", "drop.halffull", "bubbles.and.sparkles.fill", "cup.and.saucer.fill",
        "mug.fill", "cup.and.heat.waves.fill", "waterbottle.fill", "takeoutbag.and.cup.and.straw.fill",
        "fork.knife", "leaf.fill", "carrot.fill", "birthday.cake.fill",
        "popcorn.fill", "flame.fill", "snowflake", "bolt.fill",
        "heart.fill", "star.fill", "sun.max.fill", "moon.fill",
        "sparkles", "dumbbell.fill", "figure.run", "pills.fill",
    ]

    private static func builtIn(_ id: String, _ name: String, _ symbol: String,
                                _ tint: Int, _ factor: Double) -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: symbol, tint: tint, factor: factor,
                  archived: false, modifiedAt: builtInDate, traits: builtInTraits[id] ?? [])
    }

    static func builtIn(_ id: String) -> DrinkKind? {
        builtIns.first { $0.id == id }
    }

    /// Nom affiché : traduit pour une boisson intégrée, saisi pour une perso.
    static func displayName(_ drink: DrinkKind) -> String {
        switch drink.id {
        case "water": return String(localized: "Water", comment: "Drink type")
        case "sparkling": return String(localized: "Sparkling Water", comment: "Drink type")
        case "tea": return String(localized: "Tea / Herbal Tea", comment: "Drink type")
        case "coffee": return String(localized: "Coffee", comment: "Drink type")
        case "milk": return String(localized: "Milk", comment: "Drink type")
        case "juice": return String(localized: "Juice", comment: "Drink type")
        case "soda": return String(localized: "Soda", comment: "Drink type")
        case "soup": return String(localized: "Soup / Broth", comment: "Drink type")
        default: return drink.name
        }
    }

    // MARK: Boissons perso

    /// Nom sans espaces autour, de 1 à 30 caractères ; `nil` sinon.
    static func validatedName(_ raw: String) -> String? {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= maxNameLength else { return nil }
        return name
    }

    /// Ramené dans 0…1,2 au pas de 0,05. Une valeur non finie vaut 1.
    static func snappedFactor(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        let snapped = (value * 20).rounded() / 20
        return min(max(snapped, factorRange.lowerBound), factorRange.upperBound)
    }

    /// Une boisson perso venue de l'extérieur (import) respecte-t-elle les
    /// règles de la saisie : identifiant qui n'est pas celui d'une boisson
    /// intégrée, nom valide, coefficient dans 0…1,2 ?
    static func isAcceptableCustom(_ drink: DrinkKind) -> Bool {
        !drink.isBuiltIn && validatedName(drink.name) != nil
            && drink.factor.isFinite && factorRange.contains(drink.factor)
    }

    /// Les champs modifiés dans l'éditeur, posés sur la boisson telle qu'elle
    /// est au moment d'enregistrer (la synchro a pu la changer entre-temps).
    /// `nil` si elle a été archivée, ou n'existe plus, pendant que l'éditeur
    /// était ouvert : l'enregistrer la ferait revenir sur tous les appareils.
    static func applyingEdits(to current: DrinkKind?, name: String, symbol: String, // swiftlint:disable:this function_parameter_count
                              tint: Int, factor: Double, traits: DrinkTraits) -> DrinkKind? {
        guard var drink = current, !drink.archived else { return nil }
        drink.name = name
        drink.symbol = symbol
        drink.tint = tint
        drink.factor = factor
        drink.traits = traits
        return drink
    }

    /// Nouvelle boisson perso ; `nil` si le nom n'est pas valide. Un symbole
    /// hors liste ou une teinte inconnue prennent la première valeur.
    static func newCustom(name: String, symbol: String, tint: Int, factor: Double,
                          traits: DrinkTraits = [], now: Date) -> DrinkKind? {
        guard let name = validatedName(name) else { return nil }
        return DrinkKind(id: UUID().uuidString,
                         name: name,
                         symbol: customSymbols.contains(symbol) ? symbol : customSymbols[0],
                         tint: DrinkPalette.tints.indices.contains(tint) ? tint : DrinkPalette.water,
                         factor: snappedFactor(factor),
                         archived: false,
                         modifiedAt: now,
                         traits: traits)
    }

    // MARK: Recherche

    /// La boisson d'une prise : `nil` est l'eau ; une perso archivée reste
    /// trouvée (l'historique garde son nom) ; un identifiant inconnu,
    /// venu d'une version plus récente, s'affiche comme de l'eau.
    static func resolve(_ drinkID: String?, custom: [DrinkKind]) -> DrinkKind {
        guard let drinkID else { return water }
        return builtIn(drinkID) ?? custom.first { $0.id == drinkID } ?? water
    }

    static func isKnown(_ drinkID: String, custom: [DrinkKind]) -> Bool {
        builtIn(drinkID) != nil || custom.contains { $0.id == drinkID }
    }

    /// Les pastilles du formulaire : intégrées non masquées (l'eau ne se masque
    /// pas), puis les perso non archivées.
    static func visible(custom: [DrinkKind], hidden: Set<String>) -> [DrinkKind] {
        builtIns.filter { $0.id == waterID || !hidden.contains($0.id) }
            + custom.filter { !$0.archived }
    }

    /// La liste complète (« Toutes… ») : masquées comprises, archivées exclues.
    static func selectable(custom: [DrinkKind]) -> [DrinkKind] {
        builtIns + custom.filter { !$0.archived }
    }
}

// MARK: - Codage

extension DrinkKind {
    private enum CodingKeys: String, CodingKey {
        case id, name, symbol, tint, factor, archived, modifiedAt, traits
    }

    /// `traits` manque dans les fichiers d'avant les défis « sans X » : aucun
    /// trait. Une valeur illisible (texte, négative) n'en donne aucun non
    /// plus, et ne fait jamais perdre la boisson.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawTraits = (try? container.decodeIfPresent(Int.self, forKey: .traits)) ?? 0
        self.init(id: try container.decode(String.self, forKey: .id),
                  name: try container.decode(String.self, forKey: .name),
                  symbol: try container.decode(String.self, forKey: .symbol),
                  tint: try container.decode(Int.self, forKey: .tint),
                  factor: try container.decode(Double.self, forKey: .factor),
                  archived: try container.decode(Bool.self, forKey: .archived),
                  modifiedAt: try container.decode(Date.self, forKey: .modifiedAt),
                  traits: rawTraits > 0 ? DrinkTraits(rawValue: rawTraits) : [])
    }

    /// Sans trait, rien n'est écrit : le fichier d'une boisson sans trait
    /// reste octet pour octet celui d'avant. Une version précédente ignore
    /// la clé (décodage synthétisé).
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(symbol, forKey: .symbol)
        try container.encode(tint, forKey: .tint)
        try container.encode(factor, forKey: .factor)
        try container.encode(archived, forKey: .archived)
        try container.encode(modifiedAt, forKey: .modifiedAt)
        if !traits.isEmpty { try container.encode(traits.rawValue, forKey: .traits) }
    }
}
