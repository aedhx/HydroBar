//
//  SupportStoreTests.swift
//  HydroBarTests
//
//  Pack Soutien : la partie pure de SupportStore (forçage de debug, état
//  initial). StoreKit lui-même n'est pas testé ici.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

@MainActor
struct SupportStoreTests {
    @Test func debugOverrideParsesTheThreeValues() {
        #expect(SupportStore.debugOverride("locked") == .locked)
        #expect(SupportStore.debugOverride("unlocked") == .unlocked)
        #expect(SupportStore.debugOverride("legacy") == .legacy)
        #expect(SupportStore.debugOverride(nil) == nil)
        #expect(SupportStore.debugOverride("nope") == nil)
    }

    @Test func directFlavourIsUnlockedWithoutStoreKit() {
        let store = SupportStore(flavour: .direct)
        #expect(store.isUnlocked)
    }

    @Test func appStoreFlavourStartsLocked() {
        let store = SupportStore(flavour: .appStore, legacyCache: UserDefaults(suiteName: "SupportStoreTests-\(UUID())")!)
        #expect(!store.isUnlocked)
    }

    /// AppTransaction a échoué : le dernier statut connu, en cache, fait foi (spec § 4).
    @Test func cachedLegacyStatusUnlocksAnAppStoreCopy() {
        let suite = "SupportStoreTests-\(UUID())"
        let cache = UserDefaults(suiteName: suite)!
        defer { cache.removePersistentDomain(forName: suite) }
        cache.set(true, forKey: SupportPack.legacyCacheKey)
        let store = SupportStore(flavour: .appStore, legacyCache: cache)
        #expect(store.isLegacyBuyer)
        #expect(store.isUnlocked)
    }

    /// Un acheteur retrouve son thème dès le lancement, sans attendre StoreKit.
    @Test func cachedPurchaseUnlocksAndResolvesAtLaunch() {
        let suite = "SupportStoreTests-\(UUID())"
        let cache = UserDefaults(suiteName: suite)!
        defer { cache.removePersistentDomain(forName: suite) }
        cache.set(true, forKey: SupportPack.purchaseCacheKey)
        let store = SupportStore(flavour: .appStore, legacyCache: cache)
        #expect(store.hasPurchase)
        #expect(store.isUnlocked)
        #expect(store.isResolved)
        #expect(!store.isLegacyBuyer)
    }

    // MARK: État établi ou pas encore su

    @Test func appStoreStateIsUnknownUntilStoreKitAnswers() {
        let suite = "SupportStoreTests-\(UUID())"
        let cache = UserDefaults(suiteName: suite)!
        defer { cache.removePersistentDomain(forName: suite) }
        #expect(!SupportStore(flavour: .appStore, legacyCache: cache).isResolved)
        cache.set(true, forKey: SupportPack.legacyCacheKey)
        #expect(SupportStore(flavour: .appStore, legacyCache: cache).isResolved)
        #expect(SupportStore(flavour: .direct).isResolved)
    }

    @Test func publisherStaysSilentWhileUnknown() {
        let suite = "SupportStoreTests-\(UUID())"
        let cache = UserDefaults(suiteName: suite)!
        defer { cache.removePersistentDomain(forName: suite) }
        var received: [Bool] = []
        let unknown = SupportStore(flavour: .appStore, legacyCache: cache)
            .isUnlockedPublisher.sink { received.append($0) }
        #expect(received.isEmpty)
        unknown.cancel()

        let known = SupportStore(flavour: .direct).isUnlockedPublisher.sink { received.append($0) }
        #expect(received == [true])
        known.cancel()
    }

    /// Rafraîchissement en arrière-plan avant la lecture StoreKit : le widget
    /// d'un acheteur ne repasse pas à Océan.
    @Test func snapshotKeepsThePreviousThemeWhileUnknown() {
        #expect(SupportPack.snapshotRingTheme(known: false, effective: .ocean, previous: "coral") == "coral")
        #expect(SupportPack.snapshotRingTheme(known: false, effective: .ocean, previous: nil) == nil)
        #expect(SupportPack.snapshotRingTheme(known: true, effective: .ocean, previous: "coral") == "ocean")
        #expect(SupportPack.snapshotRingTheme(known: true, effective: .violet, previous: nil) == "violet")
    }

    @Test func debugOverrideWinsOverTheRealState() {
        #expect(!SupportStore.resolveUnlocked(flavour: .direct, hasPurchase: true, isLegacy: true, override: .locked))
        #expect(SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: false, override: .unlocked))
        #expect(SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: true, override: .legacy))
        #expect(!SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: false, override: nil))
    }
}
