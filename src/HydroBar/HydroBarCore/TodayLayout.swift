//
//  TodayLayout.swift
//  HydroBarCore
//
//  Disposition de l'écran Aujourd'hui sur l'iPhone (spec Personnalisation
//  § 4) : ordre et visibilité des blocs (dont « Boissons du jour », spec Boissons
//  sous l'anneau § 3), boisson de « Maintenir pour ajouter ». Réglages locaux à l'appareil, jamais synchronisés.
//
//  La lecture est tolérante (spec § 4.4 et § 12) : un bloc inconnu (version
//  plus récente) est ignoré, un bloc nouveau absent d'une disposition
//  enregistrée (« Série », arrivé avec la série calme) reprend sa place par
//  défaut. Rien ne se perd, rien n'échoue.
//

import Foundation

/// Un bloc de l'écran Aujourd'hui que l'on peut montrer ou masquer.
enum TodayBlock: String, CaseIterable, Codable {
    /// La ligne « Boissons du jour », sous la légende de l'anneau.
    case drinks
    /// La puce de la série calme (`StreakChip`), juste avant la pastille du défi.
    case streak
    case challenge
    case bonus
    case log
    case holdButton

    /// Les blocs de la vitre qui défile, dans l'ordre par défaut. « Maintenir
    /// pour ajouter » reste sous les touches : on le masque, on ne le
    /// déplace pas. Un bloc nouveau s'insère ici à sa place (« Série », juste
    /// avant le défi) : les dispositions enregistrées le reçoivent d'elles-mêmes.
    static let movableDefaultOrder: [TodayBlock] = [.drinks, .streak, .challenge, .bonus, .log]

    var isMovable: Bool { Self.movableDefaultOrder.contains(self) }
}

struct TodayLayout: Equatable {
    /// Chaîne JSON `{"hidden":[…],"order":[…]}`, vide pour la disposition par défaut.
    static let key = "todayLayout"
    /// Identifiant de la boisson du maintien, vide pour l'eau.
    static let holdDrinkKey = "holdDrinkID"

    /// Les blocs déplaçables, dans l'ordre affiché (masqués compris).
    let order: [TodayBlock]
    let hidden: Set<TodayBlock>

    /// « Complet » : tout, dans l'ordre par défaut. S'écrit `""`.
    static let standard = TodayLayout(order: TodayBlock.movableDefaultOrder, hidden: [])
    /// « Essentiel » (spec Cartes en feutrine § 2.1) : l'anneau, sa légende,
    /// la série, la ligne du journal, les touches et le maintien.
    static let essential = TodayLayout(order: TodayBlock.movableDefaultOrder,
                                       hidden: [.drinks, .challenge, .bonus, .log])

    init(order: [TodayBlock], hidden: Set<TodayBlock>) {
        self.init(rawOrder: order.map(\.rawValue), hidden: hidden)
    }

    private init(rawOrder: [String], hidden: Set<TodayBlock>) {
        self.order = Self.normalized(rawOrder)
        self.hidden = hidden
    }

    var isStandard: Bool { self == .standard }

    func isVisible(_ block: TodayBlock) -> Bool { !hidden.contains(block) }

    var visibleOrder: [TodayBlock] { order.filter(isVisible) }

    // MARK: - Modifier

    func setting(_ block: TodayBlock, visible: Bool) -> TodayLayout {
        var hidden = hidden
        if visible { hidden.remove(block) } else { hidden.insert(block) }
        return TodayLayout(order: order, hidden: hidden)
    }

    func canMove(_ block: TodayBlock, by offset: Int) -> Bool {
        guard offset != 0, let index = order.firstIndex(of: block) else { return false }
        return order.indices.contains(index + offset)
    }

    /// Le bloc monté (`offset` négatif) ou descendu ; inchangé hors bornes.
    func moving(_ block: TodayBlock, by offset: Int) -> TodayLayout {
        guard canMove(block, by: offset), let index = order.firstIndex(of: block) else { return self }
        var order = order
        order.remove(at: index)
        order.insert(block, at: index + offset)
        return TodayLayout(order: order, hidden: hidden)
    }

    // MARK: - Stockage

    /// Champs facultatifs : une valeur partielle se lit encore.
    private struct Stored: Codable {
        var order: [String]?
        var hidden: [String]?
    }

    /// Valeur absente ou illisible : la disposition par défaut. Un bloc ajouté
    /// après Essentiel la suit si c'était elle (`isEssential`), sans réécriture.
    static func decode(_ raw: String?) -> TodayLayout {
        guard let data = raw?.data(using: .utf8), !data.isEmpty,
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return .standard }
        let order = stored.order ?? []
        let hidden = Set((stored.hidden ?? []).compactMap(TodayBlock.init(rawValue:)))
        return isEssential(rawOrder: order, hidden: hidden) ? .essential : TodayLayout(rawOrder: order, hidden: hidden)
    }

    /// La valeur enregistrée est-elle Essentiel, aux blocs ajoutés depuis près ?
    /// Elle doit citer tous ceux de sa naissance (`birthBlocks`) : une
    /// disposition plus ancienne n'est jamais prise pour elle.
    static func isEssential(rawOrder: [String], hidden: Set<TodayBlock>,
                            birthBlocks: [TodayBlock] = essentialBirthBlocks) -> Bool {
        guard birthBlocks.allSatisfy({ rawOrder.contains($0.rawValue) }) else { return false }
        let added = essential.hidden.filter { !rawOrder.contains($0.rawValue) }
        return TodayLayout(rawOrder: rawOrder, hidden: hidden.union(added)) == .essential
    }

    /// `""` pour la disposition par défaut : la clé garde sa valeur initiale.
    /// Clés et blocs masqués triés, pour une valeur stable.
    func encoded() -> String {
        guard !isStandard else { return "" }
        let stored = Stored(order: order.map(\.rawValue), hidden: hidden.map(\.rawValue).sorted())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(stored), let raw = String(data: data, encoding: .utf8) else { return "" }
        return raw
    }

    /// L'ordre lu : blocs inconnus, doublons et blocs non déplaçables
    /// ignorés ; un bloc manquant est inséré juste avant le premier bloc qui
    /// le suit dans l'ordre par défaut et qui est présent, sinon à la fin. Le
    /// bloc premier par défaut (« boissons du jour ») reprend toujours la tête.
    static func normalized(_ raw: [String],
                           defaultOrder: [TodayBlock] = TodayBlock.movableDefaultOrder) -> [TodayBlock] {
        var result: [TodayBlock] = []
        for value in raw {
            guard let block = TodayBlock(rawValue: value), defaultOrder.contains(block),
                  !result.contains(block) else { continue }
            result.append(block)
        }
        for (position, block) in defaultOrder.enumerated() where !result.contains(block) {
            let next = defaultOrder[(position + 1)...].first { result.contains($0) }
            if position == 0 {
                result.insert(block, at: 0)
            } else if let next, let index = result.firstIndex(of: next) {
                result.insert(block, at: index)
            } else {
                result.append(block)
            }
        }
        return result
    }

    // MARK: - Boisson du maintien

    /// La boisson de « Maintenir pour ajouter » : l'eau par défaut, et l'eau
    /// si la boisson perso choisie est archivée ou inconnue (même règle que
    /// les touches, `QuickPresetStorage.resolvingArchived`).
    static func holdDrinkID(_ raw: String?, custom: [DrinkKind]) -> String {
        guard let raw, !raw.isEmpty else { return DrinkCatalog.waterID }
        return QuickPresetStorage.resolvingArchived([QuickPreset(ml: 1, drinkID: raw)], custom: custom)
            .first?.drinkID ?? DrinkCatalog.waterID
    }

    /// Les boissons proposées pour le maintien (mode Modifier et segment du
    /// bouton, spec Correctifs perso § 6) : les visibles, eau comprise, plus
    /// la boisson actuelle à la fin si elle est masquée.
    static func holdDrinkChoices(visible: [DrinkKind], current: DrinkKind) -> [DrinkKind] {
        visible.contains { $0.id == current.id } ? visible : visible + [current]
    }

    /// La valeur à écrire pour la boisson choisie : vide pour l'eau.
    static func holdDrinkRaw(forChoice id: String) -> String {
        id == DrinkCatalog.waterID ? "" : id
    }
}
