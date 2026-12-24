//
//  LandscapeRendererTests.swift
//  HydroBarTests
//
//  L'image du paysage (spec 2026-12-23-paysage-feutrine-design.md § 4) : un
//  seul rendu par scène, jamais pendant une ouverture ni un balayage, des
//  vignettes tirées de lui, et un cache qui compte les octets.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct LandscapeRendererTests {
    /// Le sien : le cache de l'app sert aussi aux autres tests.
    private let renderer = LandscapeRenderer(cache: LandscapeCache(limit: 32 << 20))

    private static func picture(_ light: LandscapeLight, _ count: Int, next: String? = nil) -> LandscapePicture {
        LandscapePicture(scene: Landscape(place: .mountain, light: light),
                         sewn: Array(LandscapePlace.mountain.pieceIDs?.prefix(count) ?? []), next: next)
    }

    private func blank(side: Int) throws -> CGImage {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: space,
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        return try #require(context.makeImage())
    }

    // MARK: - Un seul rendu

    @Test func aThumbnailComesFromTheOnlyRender() async throws {
        let art = try #require(LandscapeArt.bundled(.mountain)), picture = Self.picture(.evening, 6)
        let small = LandscapeRequest(picture: picture, side: 200)
        let thumbnail = try #require(await renderer.image(small, art: art, after: .zero))
        #expect(thumbnail.width == 200 && thumbnail.height == 200)
        let whole = try #require(renderer.known(LandscapeRequest(picture: picture, side: 1080)))
        #expect(whole.width == 1080 && whole.height == 1080)
        #expect(renderer.known(small) === thumbnail)
        #expect(renderer.known(LandscapeRequest(picture: picture, side: 201)) == nil)
        // Une autre taille, puis l'image entière : toujours le même rendu.
        _ = await renderer.image(LandscapeRequest(picture: picture, side: 300), art: art, after: .zero)
        #expect(renderer.image(picture, art: art) === whole)
    }

    // MARK: - Au bon moment

    /// Tant que la feuille s'ouvre ou que les mois défilent, rien n'est rendu ;
    /// un mois quitté avant la fin ne l'est jamais.
    @Test func nothingIsRenderedDuringTheOpening() async throws {
        let art = try #require(LandscapeArt.bundled(.mountain))
        let request = LandscapeRequest(picture: Self.picture(.evening, 7), side: 1080)
        let opening = Task { await renderer.image(request, art: art, after: .seconds(60)) }
        try await Task.sleep(for: .milliseconds(50))
        #expect(renderer.known(request) == nil)
        opening.cancel()
        #expect(await opening.value == nil)
        #expect(renderer.known(request) == nil)
        #expect(LandscapeRenderer.opening >= .milliseconds(350))
    }

    @Test func theNeighborsAreReadyBeforeTheyAreAskedFor() async throws {
        let neighbors = [LandscapeRequest(picture: Self.picture(.evening, 8), side: 1080), LandscapeRequest(picture: Self.picture(.evening, 9), side: 240)]
        await renderer.prepare(neighbors, pause: .milliseconds(1))
        #expect(neighbors.allSatisfy { renderer.known($0) != nil })

        let left = LandscapeRequest(picture: Self.picture(.evening, 10), side: 1080)
        let leaving = Task { await renderer.prepare([left], pause: .seconds(60)) }
        leaving.cancel()
        await leaving.value
        #expect(renderer.known(left) == nil)
    }

    // MARK: - La bonne image

    /// L'image d'un mois ne se montre jamais sous un autre. Le même mois, avec
    /// une pièce de moins, reste en place le temps du rendu.
    @Test func onlyTheAskedSceneIsShown() throws {
        let image = try blank(side: 10)
        let evening = LandscapeRequest(picture: Self.picture(.evening, 11), side: 1080)
        let rendered = LandscapeView.Rendered(scene: evening.picture.scene, image: image)
        #expect(LandscapeView.image(for: evening, rendered: rendered) === image)
        #expect(LandscapeView.image(for: LandscapeRequest(picture: Self.picture(.evening, 12), side: 1080), rendered: rendered) === image)
        #expect(LandscapeView.image(for: LandscapeRequest(picture: Self.picture(.morning, 11), side: 1080), rendered: rendered) == nil)
        #expect(LandscapeView.image(for: evening, rendered: nil) == nil)
    }

    /// La demande porte la scène et la taille : l'une ou l'autre change, le rendu repart.
    @Test func theRequestFollowsTheSizeAndTheScreen() {
        let picture = Self.picture(.evening, 5, next: "path")
        func request(_ points: CGFloat, _ scale: CGFloat) -> LandscapeRequest { LandscapeRequest(picture, points: points, displayScale: scale) }
        #expect(request(360, 3).side == 1080)
        #expect(request(500, 3).side == 1080, "jamais plus que le rendu")
        #expect(request(360, 2).side == 720)
        #expect(request(360, 2) != request(300, 2))
        #expect(request(360, 2) == request(360, 2))
    }

    /// En petit, les pointillés tomberaient sous 3:1 : ils ne se montrent pas.
    /// Au-delà de deux pixels par point, l'œil ne gagne plus rien.
    @Test func aSmallLandscapeHasNoDashes() {
        let picture = Self.picture(.evening, 5, next: "path")
        func next(_ points: CGFloat, _ scale: CGFloat) -> String? { LandscapeRequest(picture, points: points, displayScale: scale).picture.next }
        #expect(next(360, 3) == "path" && next(360, 2) == "path" && next(210, 2) == "path")
        #expect(next(160, 3) == nil && next(160, 2) == nil && next(200, 3) == nil && next(360, 1) == nil)
    }

    // MARK: - Mémoire

    /// Le cache compte les octets, pas les images : peu d'images entières, beaucoup de vignettes.
    @Test func theCacheWeighsWhatItKeeps() throws {
        let whole = try blank(side: 1080), small = try blank(side: 100)
        let cache = LandscapeCache(limit: 3 * whole.bytesPerRow * whole.height)
        let requests = (0..<10).map { LandscapeRequest(picture: Self.picture(.day, $0), side: 1080) }
        for request in requests { cache[request] = whole }
        #expect(requests.indices.filter { cache[requests[$0]] != nil } == [7, 8, 9])
        // Celle qu'on vient de montrer reste, la plus ancienne s'en va.
        _ = cache[requests[7]]
        cache[requests[0]] = whole
        #expect(requests.indices.filter { cache[requests[$0]] != nil } == [0, 7, 9])
        // Trop lourde à elle seule : gardée quand même, seule.
        let tiny = LandscapeCache(limit: 1)
        tiny[requests[0]] = small
        tiny[requests[1]] = small
        #expect(tiny[requests[0]] == nil && tiny[requests[1]] === small)

        let light = LandscapeCache(limit: 3 * whole.bytesPerRow * whole.height)
        for request in requests { light[request] = small }
        #expect(requests.allSatisfy { light[$0] === small })
    }

    @Test func theCacheEmptiesInTheBackground() throws {
        let center = NotificationCenter(), image = try blank(side: 10)
        let cache = LandscapeCache(limit: 1 << 20, emptiedBy: [.init("fond")], center: center)
        let request = LandscapeRequest(picture: Self.picture(.day, 1), side: 10)
        cache[request] = image
        center.post(name: .init("autre"), object: nil)
        #expect(cache[request] === image)
        center.post(name: .init("fond"), object: nil)
        #expect(cache[request] == nil)
    }

    // MARK: - Couleurs

    @Test func onlyRealColorsAreRead() throws {
        for hex in ["ffd667", "FFD66780"] { #expect(FeltTint(hex: hex) != nil, "\(hex)") }
        for hex in ["", "fff", "fffffff", "#fffff", "+12345", "ffffg0", "ffd6678000"] { #expect(FeltTint(hex: hex) == nil, "\(hex)") }
        func tones(_ text: String) throws -> LandscapeArt.Tones { try JSONDecoder().decode(LandscapeArt.Tones.self, from: Data(text.utf8)) }
        #expect(try tones(#"{"morning":null,"day":"ffd667","evening":"ffd66780"}"#).day == "ffd667")
        #expect(throws: DecodingError.self) { try tones(#"{"morning":null,"day":"jaune","evening":null}"#) }
        #expect(throws: DecodingError.self) { try tones(#"{"morning":null,"day":"ffd667"}"#) }
    }
}
