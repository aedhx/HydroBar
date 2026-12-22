//
//  ShareCardTests.swift
//  HydroBarTests
//
//  Les cartes de partage en image (spec Cartes en feutrine § 1.5 et 5) :
//  1 080 × 1 350 et opaques. Avec `TEST_RUNNER_HB_CARDS_DIR=<dossier>`,
//  chaque carte s'écrit aussi en PNG pour la relecture à l'œil (polices du Mac).
//

import AppKit
import Foundation
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct ShareCardTests {
    private static let week = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]

    private func check(_ card: some View, _ name: String) throws {
        let image = try #require(FeltCardRenderer.image(card))
        #expect(image.width == 1080)
        #expect(image.height == 1350)
        #expect([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo), "\(name) : canal alpha")
        guard let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] else { return }
        let url = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let data = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
        try data.write(to: url.appendingPathComponent("\(name).png"))
    }

    @Test(arguments: Milestone.allCases)
    func milestoneCardsAreOpaqueAndFullSize(milestone: Milestone) throws {
        try check(MilestoneCard(milestone: milestone, shares: Self.week), "milestone-\(milestone.rawValue)")
    }

    @Test func emptyAndFullWeeksRender() throws {
        try check(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
        try check(MilestoneCard(milestone: .days7, shares: Array(repeating: 1, count: 7)), "milestone-full-week")
    }
}
