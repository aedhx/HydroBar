//
//  FeltReserveTests.swift
//  HydroBarTests
//
//  La réserve d'images de la Feutrine : une limite en octets, rien de perdu à
//  l'écran, et les grands dessins hors du fil principal.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct FeltReserveTests {
    /// Une petite image d'essai.
    private nonisolated static func image() throws -> [CGImage] {
        [try FeltBitmap(width: 10, height: 10).image()]
    }

    private nonisolated static func key(_ tone: UInt32) -> FeltKey { .cloth(tone: tone, grain: 0, scale: 1) }

    /// Ce que pèse une image d'essai.
    private func unit() throws -> Int { try Self.image().reduce(0) { $0 + $1.bytesPerRow * $1.height } }

    /// Les plus anciennes partent quand la limite est passée, pas celle qui vient de servir.
    @Test func theLimitIsInBytes() throws {
        let unit = try unit(), reserve = FeltReserve(budget: 3 * unit)
        var drawn: [UInt32] = []
        func ask(_ tone: UInt32) { _ = autoreleasepool { reserve.images(Self.key(tone)) { try Self.image() } } }
        for tone in UInt32(1)...3 { ask(tone) }
        #expect(reserve.weight == 3 * unit)
        ask(1)
        ask(4)
        #expect(reserve.weight == 3 * unit)
        for tone in [UInt32(1), 3, 4] {
            _ = reserve.images(Self.key(tone)) { throw FeltDrawingError() }.map { _ in drawn.append(tone) }
        }
        #expect(drawn == [1, 3, 4], "la 2 est partie, les autres sont restées")
    }

    /// Ce qu'on prépare va servir : déjà là, il ne part pas avec les plus anciens.
    @Test func whatIsPreparedAgainStays() throws {
        let reserve = FeltReserve(budget: 2 * (try unit()))
        for tone in UInt32(1)...2 { _ = autoreleasepool { reserve.images(Self.key(tone), draw: Self.image) } }
        reserve.prepare(Self.key(1), draw: Self.image)
        _ = autoreleasepool { reserve.images(Self.key(3), draw: Self.image) }
        #expect(reserve.images(Self.key(1)) { throw FeltDrawingError() } != nil)
        #expect(reserve.images(Self.key(2)) { throw FeltDrawingError() } == nil)
    }

    /// Quarante et une pièces de l'écran le plus chargé (journal et formulaire), et bien plus, tiennent.
    @Test func manySmallPiecesFit() throws {
        let reserve = FeltReserve()
        for tone in UInt32(0)..<200 { _ = reserve.images(Self.key(tone), draw: Self.image) }
        #expect(reserve.weight == 200 * (try unit()))
    }

    /// Une image encore à l'écran n'est jamais redessinée, même après une alerte mémoire ; les autres sont rendues.
    @Test func releasingSparesWhatIsShown() throws {
        let reserve = FeltReserve()
        let shown = try #require(reserve.images(Self.key(1), draw: Self.image)?.first)
        autoreleasepool { _ = reserve.images(Self.key(2), draw: Self.image) }
        reserve.release()
        #expect(reserve.weight == 0)
        #expect(reserve.images(Self.key(1)) { throw FeltDrawingError() }?.first === shown)
        #expect(reserve.weight == (try unit()))
        #expect(reserve.images(Self.key(2)) { throw FeltDrawingError() } == nil)
    }

    /// Demande l'image, puis attend que la réserve prévienne d'une arrivée. La file est partagée avec
    /// les autres tests : la limite, large, ne sert qu'à ne pas attendre pour toujours.
    private func asked(_ reserve: FeltReserve, _ tone: UInt32) -> (image: CGImage?, arrival: Task<Bool, Never>) {
        let (stream, signal) = AsyncStream.makeStream(of: Bool.self)
        let image = withObservationTracking { reserve.awaited(Self.key(tone), atOnce: false, draw: Self.image)?.first } onChange: { signal.yield(true) }
        let limit = Task {
            try? await Task.sleep(for: .seconds(60))
            signal.yield(false)
        }
        return (image, Task {
            defer { limit.cancel() }
            for await isArrived in stream { return isArrived }
            return false
        })
    }

    private func wait(for reserve: FeltReserve, _ tone: UInt32) async -> CGImage? {
        while true {
            let (image, arrival) = asked(reserve, tone)
            if let image {
                arrival.cancel()
                return image
            }
            guard await arrival.value else { return nil }
        }
    }

    /// Ce que le dessin a vu, depuis un autre fil.
    private final class Trace: @unchecked Sendable {
        private let lock = NSLock()
        private var mains: [Bool] = []
        func note() { lock.withLock { mains.append(Thread.isMainThread) } }
        var seen: [Bool] { lock.withLock { mains } }
    }

    @Test func theLargeDrawingsLeaveTheMainThread() async throws {
        let reserve = FeltReserve(), trace = Trace()
        let draw: FeltReserve.Drawing = { trace.note(); return try Self.image() }
        #expect(reserve.awaited(Self.key(1), atOnce: false, draw: draw) == nil)
        #expect(reserve.awaited(Self.key(1), atOnce: false, draw: draw) == nil)
        let made = try #require(await wait(for: reserve, 1))
        #expect(trace.seen == [false], "une fois, ailleurs que sur le fil principal")
        #expect(reserve.awaited(Self.key(1), atOnce: false, draw: draw)?.first === made)
    }

    /// Une vue qui attend est prévenue de l'arrivée.
    @Test func theViewIsTold() async throws {
        let reserve = FeltReserve(), trace = Trace()
        withObservationTracking { _ = reserve.awaited(Self.key(1), atOnce: false, draw: Self.image) } onChange: { trace.note() }
        #expect(trace.seen.isEmpty)
        _ = await wait(for: reserve, 1)
        #expect(trace.seen.count == 1)
    }

    /// Le thème quitté pendant un dessin : son image n'est pas gardée.
    @Test func aDrawingFromBeforeTheReleaseIsNotKept() async throws {
        let reserve = FeltReserve(), arrival = asked(reserve, 1).arrival
        reserve.release()
        #expect(await arrival.value && reserve.weight == 0)
        #expect(await wait(for: reserve, 1) != nil)
    }

    /// Un dessin impossible n'est pas retenté à chaque image ; une alerte mémoire passée, si.
    @Test func aRefusedDrawingIsNotRetried() {
        let reserve = FeltReserve(), trace = Trace()
        let fails: FeltReserve.Drawing = { trace.note(); throw FeltDrawingError() }
        #expect(reserve.images(Self.key(1), draw: fails) == nil)
        #expect(reserve.images(Self.key(1), draw: fails) == nil)
        #expect(trace.seen.count == 1)
        reserve.release()
        #expect(reserve.images(Self.key(1), draw: Self.image) != nil)
    }

    /// L'anneau d'avant est rendu, sauf à l'écran ; ce qui attendait son tour ne se dessine pas.
    @Test func whatIsForgottenIsNeitherKeptNorDrawn() async throws {
        let reserve = FeltReserve(), trace = Trace()
        let shown = try #require(reserve.images(Self.key(1), draw: Self.image)?.first)
        autoreleasepool { for tone in UInt32(2)...3 { _ = reserve.images(Self.key(tone), draw: Self.image) } }
        // Un dessin long occupe le chevalet : le suivant attend.
        reserve.prepare(Self.key(4)) { Thread.sleep(forTimeInterval: 0.2); return try Self.image() }
        reserve.prepare(Self.key(5)) { trace.note(); return try Self.image() }
        reserve.forget { [Self.key(1), Self.key(2), Self.key(5)].contains($0) }
        #expect(reserve.weight == (try unit()))
        #expect(await wait(for: reserve, 4) != nil)
        #expect(trace.seen.isEmpty)
        #expect(reserve.images(Self.key(1)) { throw FeltDrawingError() }?.first === shown)
        #expect(reserve.images(Self.key(2)) { throw FeltDrawingError() } == nil)
        #expect(reserve.images(Self.key(3)) { throw FeltDrawingError() } != nil)
    }
}
