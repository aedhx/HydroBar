//
//  CardAssetsTests.swift
//  HydroBarTests
//
//  Les images des cartes de partage, préparées par src/marketing/render-cards.cjs
//  (spec Cartes en feutrine § 1.5) : présentes dans l'app, et légères.
//

import AppKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct CardAssetsTests {
    @Test(arguments: ["FeltTile", "FeltDrop", "FeltNumeral1", "FeltNumeral7", "FeltNumeral30", "FeltNumeral100", "FeltNumeral365"])
    func everyImageIsInTheApp(name: String) {
        #expect(NSImage(named: name) != nil)
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theImagesStayUnderOneAndAHalfMegabytes() {
        let folder = SourceCatalog.root.appendingPathComponent("HydroBarUI/CardAssets.xcassets")
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey])
        let total = (files?.allObjects as? [URL] ?? []).reduce(0) { sum, url in
            sum + ((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        #expect(total > 100_000)
        #expect(total < 1_500_000)
    }
}
