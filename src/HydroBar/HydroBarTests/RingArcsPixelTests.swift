//
//  RingArcsPixelTests.swift
//  HydroBarTests
//
//  L'anneau du Mac, relu à l'image : le dégradé en diagonale de l'anneau
//  d'eau de l'iPhone, sans couture, bouts arrondis compris.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct RingArcsPixelTests {
    private static let margin: CGFloat = 20, diameter: CGFloat = 180, line: CGFloat = 12

    private func ring(_ progress: Double, theme: RingTheme = .ocean, dark: Bool = true, line: CGFloat = line) throws -> ScreenPixels {
        try ScreenPixels(RingArcs(progress: progress, isGoalReached: progress >= 1, lineWidth: line, theme: theme)
            .frame(width: Self.diameter, height: Self.diameter)
            .padding(Self.margin), dark: dark, png: "ring-\(theme.rawValue)-\(Int(progress * 100))-\(dark ? "dark" : "light")")
    }

    /// La couleur au milieu du trait, `degrees` après midi.
    private func color(_ image: ScreenPixels, at degrees: Double) -> SIMD4<Int> {
        let angle = degrees * .pi / 180, center = Self.margin + Self.diameter / 2
        return image.color(center + sin(angle) * Self.diameter / 2, center - cos(angle) * Self.diameter / 2)
    }

    /// Le bout arrondi dépasse l'arc de la moitié du trait : 3,8°. Les couleurs du
    /// système bougent d'une dizaine de niveaux d'un degré à l'autre ; la couture, de 60.
    @Test(arguments: [0.05, 0.5, 0.75, 0.99, 1])
    func theFirstLapHasNoSeam(progress: Double) throws {
        for theme in RingTheme.allCases {
            for dark in [true, false] {
                let image = try ring(progress, theme: theme, dark: dark)
                let end = min(progress * 360 + 3, 360)
                for degrees in stride(from: -3.0, to: end - 1, by: 1) {
                    let step = ScreenPixels.gap(color(image, at: degrees), color(image, at: degrees + 1))
                    #expect(step < 20, "\(theme) \(dark) : saut de \(step) à \(degrees)°")
                }
            }
        }
    }

    /// Comme sur iPhone : le clair en haut à droite, le profond en bas à gauche.
    @Test func theGradientRunsAlongTheDiagonal() throws {
        let image = try ring(0.99)
        let light = color(image, at: 45), deep = color(image, at: 225), left = color(image, at: 315), right = color(image, at: 135)
        #expect(light.y > deep.y + 35)
        #expect(ScreenPixels.gap(left, right) < 6)
        #expect(deep.y < left.y && left.y < light.y)
    }

    /// Passé l'objectif, le second tour se détache : une teinte pleine, plus foncée.
    @Test(arguments: [1.2, 1.75, 2])
    func theSecondLapIsAPlainDarkerTint(progress: Double) throws {
        for theme in RingTheme.allCases {
            let first = try ring(1, theme: theme), second = try ring(progress, theme: theme)
            let start = color(second, at: 5)
            for degrees in stride(from: 5.0, to: (progress - 1) * 360 - 3, by: 5) {
                let here = color(second, at: degrees), below = color(first, at: degrees)
                #expect(ScreenPixels.gap(here, start) < 4)
                #expect(here.x + here.y + here.z < below.x + below.y + below.z - 60)
            }
        }
    }

    /// Le vert du second tour de l'iPhone (`RingColors.goalLap2`, Océan).
    @Test func theSecondLapHasTheIPhoneGreen() throws {
        let green = color(try ring(1.5), at: 90)
        #expect(ScreenPixels.gap(green, SIMD4(0x1F, 0x9E, 0x45, 255)) < 16, "\(green)")
    }

    @Test func anEmptyRingShowsNoDot() throws {
        let image = try ring(0)
        #expect(ScreenPixels.gap(color(image, at: 0), color(image, at: 180)) < 3)
    }

    /// Le repère d'allure traverse le trait en son milieu, comme sur iPhone.
    @Test(arguments: [(180.0, 12.0), (96, 7)])
    func thePaceMarkerSitsOnTheArc(diameter: Double, line: Double) throws {
        let marker = RingPaceMarker(expected: 0.25, diameter: diameter, lineWidth: line, pulses: 0)
            .frame(width: diameter, height: diameter)
            .padding(Self.margin)
        let image = try ScreenPixels(marker, dark: false, png: "pace-\(Int(diameter))")
        let inked = try #require(image.inkedColumns(rows: 0...(diameter + 2 * Self.margin - 1)).first)
        // À trois heures : le trait est centré sur le bord droit de l'anneau.
        #expect(abs((inked.lowerBound + inked.upperBound) / 2 - (Self.margin + diameter)) <= 0.5, "\(inked)")
    }
}
