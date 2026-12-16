//
//  HapticPatternTests.swift
//  HydroBarTests
//
//  Les motifs haptiques sont des données (spec Sensations § 2 et § 5) : on
//  vérifie leur forme, ce que l'iPhone ne peut pas faire au simulateur.
//

import Foundation
import Testing
@testable import HydroBar

private func continuous(_ pattern: HapticPattern) -> HapticEvent? {
    pattern.events.first { $0.kind == .continuous }
}

@Test func hapticPourGrowsWithTheVolume() {
    let small = HapticPatterns.pour(volumeMl: 150)
    let medium = HapticPatterns.pour(volumeMl: 500)
    let large = HapticPatterns.pour(volumeMl: 1_000)
    #expect(abs(small.duration - 0.4) < 1e-9)
    #expect(abs(large.duration - 1.2) < 1e-9)
    #expect(medium.duration > small.duration && medium.duration < large.duration)
    #expect(abs((continuous(small)?.intensity ?? 0) - 0.25) < 1e-9)
    #expect(abs((continuous(large)?.intensity ?? 0) - 0.45) < 1e-9)
}

@Test func hapticPourIsBoundedOutsideItsRange() {
    #expect(HapticPatterns.pour(volumeMl: 50) == HapticPatterns.pour(volumeMl: 150))
    #expect(HapticPatterns.pour(volumeMl: 3_000) == HapticPatterns.pour(volumeMl: 1_000))
    #expect(HapticPatterns.pour(volumeMl: .nan) == HapticPatterns.pour(volumeMl: 150))
    #expect(abs(HapticPatterns.pourDuration(volumeMl: 1_000) - 1.2) < 1e-9)
}

@Test func hapticPourHasGlugsAndEndsWithATap() {
    let pattern = HapticPatterns.pour(volumeMl: 150)
    let transients = pattern.events.filter { $0.kind == .transient }
    #expect(transients.count >= 2)
    let last = pattern.events.last
    #expect(last?.kind == .transient)
    #expect(abs((last?.time ?? 0) - pattern.duration) < 1e-9)
}

@Test func hapticEveryPatternIsWellFormed() {
    for pattern in HapticPatterns.all {
        #expect(!pattern.events.isEmpty, "\(pattern.name)")
        #expect(pattern.events.map(\.time) == pattern.events.map(\.time).sorted(), "\(pattern.name)")
        for event in pattern.events {
            #expect((0...1).contains(event.intensity), "\(pattern.name)")
            #expect((0...1).contains(event.sharpness), "\(pattern.name)")
            #expect(event.time >= 0 && event.duration >= 0, "\(pattern.name)")
            if event.kind == .transient { #expect(event.duration == 0, "\(pattern.name)") }
        }
        #expect(pattern.intensityCurve.map(\.time) == pattern.intensityCurve.map(\.time).sorted(), "\(pattern.name)")
        #expect(pattern.intensityCurve.allSatisfy { (0...1).contains($0.value) }, "\(pattern.name)")
    }
}

@Test func hapticGoalReachedSwellsThenTapsThreeTimes() {
    let pattern = HapticPatterns.goalReached
    #expect(pattern.intensityCurve.first?.value == 0)
    #expect(pattern.intensityCurve.last?.value == 1)
    let taps = pattern.events.filter { $0.kind == .transient }
    #expect(taps.map(\.time) == [0.6, 0.75, 0.9])
    #expect(taps.map(\.intensity) == [0.8, 0.9, 1])
}

@Test func hapticUndoStepsDown() {
    let intensities = HapticPatterns.undo.events.map(\.intensity)
    #expect(intensities == [0.6, 0.45, 0.3])
}

@Test func hapticGulpsQuickenWithTheFlow() {
    #expect(HapticPatterns.gulpInterval(flow: 0) == 0.45)
    #expect(abs(HapticPatterns.gulpInterval(flow: 1) - 0.18) < 1e-9)
    #expect(abs(HapticPatterns.gulpInterval(flow: 5) - 0.18) < 1e-9)
    #expect(HapticPatterns.glassGulp(flow: 0).events.first?.intensity == 0.4)
    #expect(abs((HapticPatterns.glassGulp(flow: 1).events.first?.intensity ?? 0) - 0.7) < 1e-9)
}

@Test func hapticHoldRampRisesWithTheAmount() {
    #expect(HapticPatterns.holdIntensity(holdTotalMl: 0) == 0.1)
    #expect(abs(HapticPatterns.holdIntensity(holdTotalMl: HoldToAdd.fullFillMl) - 0.6) < 1e-9)
    #expect(abs(HapticPatterns.holdIntensity(holdTotalMl: 5_000) - 0.6) < 1e-9)
}

@Test func hapticWaterTextureStartsAboveItsThreshold() {
    var water = WaterHaptics()
    #expect(water.update(energy: 0.05, impact: nil, now: 0).texture == .none)
    guard case let .start(intensity, sharpness) = water.update(energy: 0.1, impact: nil, now: 0.1).texture else {
        Issue.record("la texture devait démarrer")
        return
    }
    #expect(abs(intensity - 0.035) < 1e-9)
    #expect(abs(sharpness - 0.12) < 1e-9)
    #expect(water.isPlaying)
}

@Test func hapticWaterTextureStopsWithHysteresis() {
    var water = WaterHaptics()
    _ = water.update(energy: 0.5, impact: nil, now: 0)
    // Entre les deux seuils : la texture continue (mise à jour), sans s'arrêter.
    guard case let .update(intensity, _) = water.update(energy: 0.05, impact: nil, now: 1).texture else {
        Issue.record("une mise à jour était attendue entre les deux seuils")
        return
    }
    #expect(abs(intensity - 0.0175) < 1e-9)
    #expect(water.update(energy: 0.02, impact: nil, now: 2).texture == .stop)
    #expect(!water.isPlaying)
}

@Test func hapticWaterTextureIsCapped() {
    #expect(WaterHaptics.textureIntensity(energy: 1) == 0.35)
    #expect(WaterHaptics.textureIntensity(energy: 7) == 0.35)
    #expect(abs(WaterHaptics.textureSharpness(energy: 1) - 0.3) < 1e-9)
}

@Test func hapticWaterUpdatesAtMostThirtyTimesASecond() {
    var water = WaterHaptics()
    _ = water.update(energy: 0.5, impact: nil, now: 10)
    #expect(water.update(energy: 0.5, impact: nil, now: 10.01).texture == .none)
    if case .update = water.update(energy: 0.5, impact: nil, now: 10.04).texture {} else {
        Issue.record("une mise à jour était attendue après 1/30 s")
    }
}

@Test func hapticWaterKnocksAreSpacedOut() {
    var water = WaterHaptics()
    let first = water.update(energy: 0, impact: 0.5, now: 0).knock
    #expect(first == HapticPatterns.waterKnock(strength: 0.5))
    #expect(abs((first?.events.first?.intensity ?? 0) - 0.4) < 1e-9)
    #expect(water.update(energy: 0, impact: 1, now: 0.05).knock == nil)
    #expect(water.update(energy: 0, impact: 1, now: 0.13).knock != nil)
}

@Test func hapticWaterResetStopsTheTexture() {
    var water = WaterHaptics()
    let wasPlayingAtStart = water.reset()
    #expect(!wasPlayingAtStart)
    _ = water.update(energy: 0.5, impact: nil, now: 0)
    let wasPlaying = water.reset()
    #expect(wasPlaying)
    if case .start = water.update(energy: 0.5, impact: nil, now: 0.01).texture {} else {
        Issue.record("la texture devait repartir après reset")
    }
}

@Test func hapticSettingsDefaultToOn() throws {
    let name = "hapticSettingsTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    #expect(HapticSettings.isEnabled(defaults))
    #expect(HapticSettings.isWaterEnabled(defaults))
    defaults.set(false, forKey: HapticSettings.waterKey)
    #expect(HapticSettings.isEnabled(defaults))
    #expect(!HapticSettings.isWaterEnabled(defaults))
    defaults.set(true, forKey: HapticSettings.waterKey)
    defaults.set(false, forKey: HapticSettings.enabledKey)
    #expect(!HapticSettings.isEnabled(defaults))
    #expect(!HapticSettings.isWaterEnabled(defaults))
}

@Test func hapticSettingsStayOnTheDevice() {
    #expect(SyncedSettings.keys.isDisjoint(with: HapticSettings.keys))
    #expect(DeviceOnlyKeys.all.isDisjoint(with: HapticSettings.keys))
}
