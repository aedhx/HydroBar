//
//  FeltReserve.swift
//  HydroBarUI
//
//  Les images déjà dessinées de la Feutrine : pièces, trames, mer, anneau. Les
//  grandes se dessinent hors du fil principal ; en attendant, la vue montre un
//  aplat de la même couleur (`FeltArrival`). La réserve se limite en octets et
//  rend sa mémoire à la demande, sans jamais perdre une image encore à l'écran.
//

import SwiftUI
import os

/// Une image impossible à créer (mémoire, taille) : la vue garde son aplat.
struct FeltDrawingError: Error {}

/// Ce qui distingue une image d'une autre.
enum FeltKey: Hashable {
    case piece(radius: CGFloat, height: CGFloat?, tone: UInt32, grain: Double, lift: FeltLift, scale: CGFloat)
    case cloth(tone: UInt32, grain: Double, scale: CGFloat)
    case sea(isNight: Bool, isPlain: Bool, width: CGFloat, scale: CGFloat)
    case ring(FeltRingMaterial.Part, FeltRingSize, tone: UInt32, scale: CGFloat)
}

@MainActor @Observable
final class FeltReserve {
    static let shared = FeltReserve()
    typealias Drawing = @Sendable () throws -> [CGImage]

    /// Un seul dessin à la fois, dans l'ordre demandé : le premier écran d'abord, et un seul
    /// processeur occupé. Le pinceau, lui, ne gêne pas les autres fils (`FeltBitmap.layer`).
    private static let easel = DispatchQueue(label: "HydroBar.FeltReserve", qos: .userInitiated)

    private struct Shown { weak var image: CGImage? }

    /// Un dessin demandé. Repris avant son tour, il n'est pas fait.
    private final class Order: Sendable {
        private let withdrawn = OSAllocatedUnfairLock(initialState: false)
        var isWithdrawn: Bool { withdrawn.withLock { $0 } }
        func withdraw() { withdrawn.withLock { $0 = true } }
    }

    private struct Slot {
        /// Gardées par la réserve ; nil : seulement retrouvées tant qu'une vue les montre.
        var held: [CGImage]?
        let shown: [Shown]
        let weight: Int
        var rank: Int

        var images: [CGImage]? {
            if let held { return held }
            let alive = shown.compactMap(\.image)
            return alive.count == shown.count ? alive : nil
        }
    }

    /// Change à chaque dessin arrivé : une vue qui attend se relit.
    private var arrivals = 0
    /// Combien de fois la réserve a été vidée : ce qu'on avait préparé est à refaire.
    private(set) var emptied = 0
    @ObservationIgnored private var slots: [FeltKey: Slot] = [:]
    @ObservationIgnored private var inProgress: [FeltKey: Order] = [:]
    /// Les dessins impossibles : on ne les retente pas à chaque image.
    @ObservationIgnored private var refused: Set<FeltKey> = []
    @ObservationIgnored private var rank = 0
    /// Le grand anneau d'une apparence, le fond et les pièces des deux : 63 Mo au plus sur le plus grand iPhone.
    private let budget: Int

    init(budget: Int = 70_000_000) { self.budget = budget }

    /// Ce que la réserve garde, en octets.
    var weight: Int { slots.values.reduce(0) { $0 + ($1.held == nil ? 0 : $1.weight) } }

    /// Ce qui reste en mémoire : gardé par la réserve, ou seulement montré par une vue.
    var footprint: Int { slots.values.reduce(0) { $0 + ($1.images == nil ? 0 : $1.weight) } }

    /// Des dessins sont en cours, à côté.
    var isDrawing: Bool { !inProgress.isEmpty }

    /// L'image, dessinée sur-le-champ s'il le faut : pour une petite pièce. Nil : impossible.
    func images(_ key: FeltKey, draw: Drawing) -> [CGImage]? {
        if let known = known(key) { return known }
        guard !refused.contains(key) else { return nil }
        return keep(try? draw(), for: key)
    }

    /// L'image si elle est prête. Sinon nil : elle se dessine à côté, et la vue qui a demandé se relit
    /// à son arrivée. `atOnce` : tout de suite, pour un rendu hors écran qui n'a pas de second passage.
    func awaited(_ key: FeltKey, atOnce: Bool, draw: @escaping Drawing) -> [CGImage]? {
        if let known = known(key) { return known }
        if atOnce { return images(key, draw: draw) }
        _ = arrivals
        prepare(key, draw: draw)
        return nil
    }

    /// Lance le dessin hors du fil principal, une seule fois. Déjà là, l'image redevient récente : elle va servir.
    func prepare(_ key: FeltKey, draw: @escaping Drawing) {
        guard known(key) == nil, !refused.contains(key), inProgress[key] == nil else { return }
        let order = Order()
        inProgress[key] = order
        Self.easel.async {
            let made = order.isWithdrawn ? nil : autoreleasepool { try? draw() }
            Task { @MainActor in self.arrived(made, for: key, order: order) }
        }
    }

    /// Alerte mémoire, ou thème quitté : tout ce qui n'est plus à l'écran s'en va.
    func release() {
        emptied += 1
        refused = []
        forget { _ in true }
    }

    /// Ces images-là ne serviront plus : rendues, sauf à l'écran, et celles qui attendent leur tour ne se dessinent pas.
    func forget(where isUseless: (FeltKey) -> Bool) {
        for (key, order) in inProgress where isUseless(key) {
            order.withdraw()
            inProgress[key] = nil
        }
        for key in slots.keys where isUseless(key) { slots[key]?.held = nil }
        forgetTheGone()
    }

    private func arrived(_ made: [CGImage]?, for key: FeltKey, order: Order) {
        // Reprise entre-temps : si elle sert encore, la vue l'attend toujours et la redemande.
        if inProgress[key] === order {
            inProgress[key] = nil
            _ = known(key) ?? keep(made, for: key)
        }
        arrivals += 1
    }

    private func known(_ key: FeltKey) -> [CGImage]? {
        guard let images = slots[key]?.images else { return nil }
        rank += 1
        slots[key]?.rank = rank
        if slots[key]?.held == nil {
            slots[key]?.held = images
            slim(sparing: key)
        }
        return images
    }

    private func keep(_ made: [CGImage]?, for key: FeltKey) -> [CGImage]? {
        guard let made else {
            refused.insert(key)
            return nil
        }
        rank += 1
        slots[key] = Slot(held: made, shown: made.map { Shown(image: $0) }, weight: made.reduce(0) { $0 + $1.bytesPerRow * $1.height }, rank: rank)
        slim(sparing: key)
        return made
    }

    /// Au-delà du budget, les plus anciennes partent ; celle qu'on vient de demander reste.
    private func slim(sparing key: FeltKey) {
        var weight = weight
        guard weight > budget else { return }
        for (old, slot) in slots.sorted(by: { $0.value.rank < $1.value.rank }) where slot.held != nil && old != key && weight > budget {
            slots[old]?.held = nil
            weight -= slot.weight
        }
        forgetTheGone()
    }

    private func forgetTheGone() { slots = slots.filter { $0.value.images != nil } }
}

extension EnvironmentValues {
    /// Un rendu hors écran (`ImageRenderer`) n'a pas de second passage : la matière s'y dessine sur-le-champ.
    @Entry var drawsFeltAtOnce = false
}

/// L'aplat tout de suite ; la matière, une fois prête, fond par-dessus. L'aplat ne
/// part qu'ensuite : on ne voit jamais au travers. Les deux restent en place, seule leur
/// opacité change : une vue qui sort se fige, et l'anneau qui se remplit en montrerait deux.
struct FeltArrival<Material: View, Flat: View>: View {
    let isReady: Bool
    @ViewBuilder let material: Material
    @ViewBuilder let flat: Flat

    var body: some View {
        ZStack {
            flat.animation(isReady ? .linear(duration: 0.05).delay(0.25) : nil) { $0.opacity(isReady ? 0 : 1) }
            ZStack { if isReady { material.transition(.identity) } }
                .animation(isReady ? .easeOut(duration: 0.25) : nil) { $0.opacity(isReady ? 1 : 0) }
        }
    }
}
