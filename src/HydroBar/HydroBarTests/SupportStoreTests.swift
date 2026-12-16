//
//  SupportStoreTests.swift
//  HydroBarTests
//
//  Pack Soutien : la partie pure de SupportStore (forçage de debug, état
//  initial). StoreKit lui-même n'est pas testé ici.
//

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

    @Test func debugOverrideWinsOverTheRealState() {
        #expect(!SupportStore.resolveUnlocked(flavour: .direct, hasPurchase: true, isLegacy: true, override: .locked))
        #expect(SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: false, override: .unlocked))
        #expect(SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: true, override: .legacy))
        #expect(!SupportStore.resolveUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: false, override: nil))
    }
}
