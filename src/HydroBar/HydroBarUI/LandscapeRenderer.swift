//
//  LandscapeRenderer.swift
//  HydroBar
//
//  L'image du paysage (spec 2026-12-23-paysage-feutrine-design.md § 4). Seul
//  SwiftUI sait la dessiner, et sur le fil principal : une image de 480 px y
//  coûte autant qu'une de 1 080. D'où un seul rendu par scène, jamais pendant
//  une ouverture ni un balayage, et des vignettes réduites à part.
//

import SwiftUI

/// Une image à montrer : ce qu'elle montre, et son côté en pixels.
struct LandscapeRequest: Hashable {
    let picture: LandscapePicture
    let side: Int

    init(picture: LandscapePicture, side: Int) {
        self.picture = picture
        self.side = side
    }

    /// Ce que l'écran demande. En petit, la pièce à venir ne se montre pas : ses
    /// pointillés n'auraient plus leur contraste. L'œil ne distingue guère plus
    /// de deux pixels par point : un écran plus fin n'y change rien.
    init(_ picture: LandscapePicture, points: CGFloat, displayScale: CGFloat) {
        var shown = picture
        if points * min(displayScale, 2) < CGFloat(LandscapeDashes.smallestSide) { shown.next = nil }
        self.init(picture: shown, side: min(Int((points * displayScale).rounded(.up)), Int(LandscapeArt.side)))
    }
}

/// Les derniers rendus : le même mois sert à plusieurs écrans. Les images
/// restent selon leur poids et leur dernier usage. Pas `NSCache` : au-delà de
/// sa limite il garde les premières venues, donc pas les mois voisins.
@MainActor
final class LandscapeCache {
    private let limit: Int
    /// De la plus récemment montrée à la plus ancienne.
    private var recent: [(request: LandscapeRequest, image: CGImage)] = []

    /// - Parameters:
    ///   - limit: en octets. Une image entière en pèse 4,7 millions.
    ///   - emptiedBy: ce qui le vide ; un écran ouvert garde sa propre image.
    init(limit: Int, emptiedBy names: [Notification.Name] = [], center: NotificationCenter = .default) {
        self.limit = limit
        for name in names {
            // Il vit autant que l'app : l'observateur n'est jamais retiré.
            _ = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.recent = [] }
            }
        }
    }

    subscript(request: LandscapeRequest) -> CGImage? {
        get {
            guard let index = recent.firstIndex(where: { $0.request == request }) else { return nil }
            recent.insert(recent.remove(at: index), at: 0)
            return recent[0].image
        }
        set {
            recent.removeAll { $0.request == request }
            guard let newValue else { return }
            recent.insert((request, newValue), at: 0)
            var weight = 0
            let kept = recent.prefix { weight += $0.image.bytesPerRow * $0.image.height; return weight <= limit }
            // Toujours la dernière, même plus lourde que la limite.
            recent = Array(recent.prefix(max(kept.count, 1)))
        }
    }
}

@MainActor
final class LandscapeRenderer {
    /// Le cache tient six ou sept images entières, et leurs vignettes.
    static let shared = LandscapeRenderer(cache: LandscapeCache(limit: 32 << 20, emptiedBy: restNames))

    /// L'attente avant un rendu : le temps qu'une feuille s'ouvre ou qu'un
    /// balayage se pose. Un mois seulement traversé n'est jamais rendu.
    nonisolated static let opening: Duration = .milliseconds(500)

    #if os(iOS)
    /// L'app n'est plus à l'écran : rien à garder.
    private static let restNames = [UIApplication.didEnterBackgroundNotification, UIApplication.didReceiveMemoryWarningNotification]
    #else
    private static let restNames = [NSApplication.didResignActiveNotification]
    #endif

    private let cache: LandscapeCache

    init(cache: LandscapeCache) { self.cache = cache }

    func known(_ request: LandscapeRequest) -> CGImage? { cache[request] }

    /// Le seul rendu, à 1 080 de côté : tout de suite, sur le fil principal.
    func image(_ picture: LandscapePicture, art: LandscapeArt) -> CGImage? {
        let request = LandscapeRequest(picture: picture, side: Int(LandscapeArt.side))
        if let image = cache[request] { return image }
        let renderer = ImageRenderer(content: LandscapeDrawing(art: art, picture: picture))
        renderer.scale = 1
        renderer.isOpaque = true
        guard let image = renderer.cgImage else { return nil }
        cache[request] = image
        return image
    }

    /// L'image demandée, tout de suite si elle est connue, sinon après `rest`.
    /// `nil` si l'écran n'en veut plus entre-temps.
    func image(_ request: LandscapeRequest, art: LandscapeArt, after rest: Duration) async -> CGImage? {
        if let image = cache[request] { return image }
        try? await Task.sleep(for: rest)
        guard !Task.isCancelled, let whole = image(request.picture, art: art) else { return nil }
        let side = request.side
        guard side < whole.width else { return whole }
        guard let small = await Task.detached(priority: .userInitiated, operation: { Self.reduced(whole, to: side) }).value else { return whole }
        cache[request] = small
        return small
    }

    /// Prépare les mois voisins, un par un, avec une pause avant chacun : à
    /// lancer une fois l'écran au repos, dans une tâche qu'il annule en partant
    /// ou en changeant de mois.
    func prepare(_ requests: [LandscapeRequest], pause: Duration = LandscapeRenderer.opening) async {
        for request in requests where cache[request] == nil {
            guard !Task.isCancelled, let art = LandscapeArt.bundled(request.picture.scene.place) else { continue }
            _ = await image(request, art: art, after: pause)
        }
    }

    /// Hors du fil principal : seul le rendu l'exige.
    private nonisolated static func reduced(_ image: CGImage, to side: Int) -> CGImage? {
        assert(!Thread.isMainThread)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        return context.makeImage()
    }
}
