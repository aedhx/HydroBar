//
//  FeltPopoverTests.swift
//  HydroBarTests
//
//  La Feutrine dans le popover du Mac : elle s'y lit, n'en change pas la
//  hauteur, ne gagne pas les Réglages et ne garde rien au repos.
//

#if os(macOS)
import SwiftUI
import Testing
@testable import HydroBar

@Suite(.serialized) @MainActor struct FeltPopoverTests {
    private let manager = HydrationManager.shared

    /// Le thème enregistré pendant `body`, sans rendre la main : les autres suites ne le voient pas.
    private func with<Value>(_ theme: AppTheme?, _ body: () throws -> Value) rethrows -> Value {
        let defaults = UserDefaults.standard, before = defaults.string(forKey: AppTheme.storageKey)
        defaults.set(theme?.rawValue, forKey: AppTheme.storageKey)
        defer { defaults.set(before, forKey: AppTheme.storageKey) }
        return try body()
    }

    private func size(_ view: some View) -> CGSize {
        let host = NSHostingView(rootView: view.environmentObject(SupportStore(flavour: .appStore)))
        host.layoutSubtreeIfNeeded()
        return host.fittingSize
    }

    /// Dans la suite entière, un champ mesure parfois 1 pt de trop, au hasard : le système semble le mesurer avant sa police.
    private func steadySize(_ view: some View) -> CGSize {
        (0..<4).map { _ in size(view) }.min { $0.height < $1.height } ?? .zero
    }

    // MARK: - Lire

    /// L'anneau du clavier se voit partout où un bouton se pose.
    @Test func theFocusRingShows() {
        for palette in [FeltPalette.day, .night] {
            for (place, tone) in ["ciel": palette.sky, "carte": palette.card, "plaque": palette.plate, "touche": palette.key] {
                #expect(palette.skyAccent.contrast(with: tone) >= 3, "\(place), nuit \(palette.isNight)")
            }
        }
    }

    /// Un réglage d'accessibilité ou une mise à jour ne change pas le thème de qui n'a rien choisi.
    @Test func theMacStartsInGlass() throws {
        let probe = { try ScreenPixels(Probe().modifier(CardStyleRoot()), dark: false) }
        #expect(try with(nil, probe) == with(.glass, probe))
        #expect(try with(nil, probe) != with(.felt, probe))
    }

    private struct Probe: View {
        @Environment(\.isFelt) private var isFelt
        var body: some View { (isFelt ? Color.red : .blue).frame(width: 4, height: 4) }
    }

    // MARK: - La hauteur

    /// Passer d'un thème à l'autre ne bouge rien : mêmes marges, mêmes lignes.
    @Test func thePopoverKeepsItsSize() {
        let day = Calendar.current.startOfDay(for: Date())
        func sizes() -> [String: CGSize] {
            ["Aujourd'hui": steadySize(MainView()),
             "statistiques": steadySize(PopoverPage(StatisticsView(manager: manager, onEditCue: { _ in }, onOpenDay: { _ in }))),
             "un jour": steadySize(PopoverPage(DayDetailView(manager: manager, day: day, onBack: {}))),
             "boisson oubliée": steadySize(PopoverPage(PastDrinkForm(manager: manager, day: nil, onAdded: { _ in }, onDone: {}))),
             "déclic": steadySize(PopoverPage(HabitCueEditorMac(manager: manager, draft: .constant(manager.habitCueDraft()), onClose: {})))]
        }
        let glass = with(.glass, sizes), felt = with(.felt, sizes)
        #expect(glass.values.allSatisfy { $0.width == 320 && $0.height > 100 }, "\(glass)")
        #expect(glass == felt)
    }

    /// Les commandes taillées dans la feutrine ont la hauteur de celles du système.
    @Test func theControlsKeepTheirHeight() {
        func heights(_ style: CardStyle) -> [String: CGFloat] {
            func height(_ view: some View) -> CGFloat {
                steadySize(view.environment(\.isFelt, style == .felt).environment(\.cardStyle, style)).height
            }
            func button(_ label: some View) -> some View {
                Group {
                    if style == .felt { Button {} label: { label }.buttonStyle(FeltPopoverButtonStyle()) } else { Button {} label: { label } }
                }
            }
            let icon = Label("Partager", systemImage: "square.and.arrow.up")
            return ["petit": height(button(Text(verbatim: "Boire")).controlSize(.small)), "normal": height(button(Text(verbatim: "Boire"))),
                    "petit, icône": height(button(icon).controlSize(.small)), "icône": height(button(icon)),
                    "champ": height(TextField("", text: .constant("20")).popoverField().frame(width: 70)),
                    "petit texte": height(TextField("", text: .constant("20")).popoverField().font(Theme.Font.callout).frame(width: 70))]
        }
        #expect(heights(.glass) == heights(.felt))
    }

    /// La hauteur animée du popover ne redessine rien : le ciel est un carreau, la carte neuf morceaux.
    @Test func anotherHeightDrawsNothingNew() throws {
        func render(_ height: CGFloat) throws {
            _ = try ScreenPixels(Color.clear.frame(width: 320, height: height).modifier(PopoverCard()).modifier(PopoverGround())
                .environment(\.isFelt, true).environment(\.cardStyle, .felt), dark: false)
        }
        try render(400)
        let weight = FeltReserve.shared.weight
        #expect(weight > 0)
        for height in [401, 655.5, 900] { try render(height) }
        #expect(FeltReserve.shared.weight == weight)
    }

    // MARK: - Les Réglages

    /// La fenêtre des Réglages reste en Verre ; seule la carte du choix change.
    @Test func theSettingsStayInGlass() throws {
        func page(_ theme: AppTheme) throws -> ScreenPixels {
            try with(theme) {
                try ScreenPixels(SettingsCard(title: Text(verbatim: "Carte")) { Text(verbatim: "Ligne").foregroundStyle(Theme.label2) }
                    .frame(width: 400).modifier(CardStyleRoot(forced: .glass)), dark: false)
            }
        }
        #expect(try page(.glass) == page(.felt))
    }

    /// Le style des cartes appartient au Verre : la carte « Apparence » le cache sous la Feutrine.
    @Test func theCardStyleHidesUnderFelt() {
        func height() -> CGFloat { size(AppearanceSettingsCard().frame(width: SettingsLayout.pageWidth).fixedSize(horizontal: false, vertical: true)).height }
        let glass = with(.glass, height), felt = with(.felt, height)
        #expect(glass > felt + 60, "\(glass), \(felt)")
        #expect(AppearanceSettingsCard.footer(isFelt: false, reduceTransparency: true).contains(CardStyleText.reducedTransparencyFooter))
        #expect(AppearanceSettingsCard.footer(isFelt: true, reduceTransparency: true) == ThemeText.footer)
        #expect(AppearanceSettingsCard.footer(isFelt: false, reduceTransparency: false) == ThemeText.footer)
    }

    // MARK: - Au repos

    private nonisolated static let key = FeltKey.cloth(tone: 1, grain: 0, scale: 1)

    private func filled() -> FeltReserve {
        let reserve = FeltReserve()
        autoreleasepool { _ = reserve.images(Self.key) { [try FeltBitmap(width: 10, height: 10).image()] } }
        return reserve
    }

    @Test func aClosedPopoverGivesItsClothBack() async throws {
        let reserve = filled(), keeper = FeltPopoverKeeper(reserve: reserve, rest: .milliseconds(30))
        keeper.opened()
        keeper.closed()
        #expect(reserve.weight > 0, "rouvert aussitôt, rien ne se redessine")
        for _ in 0..<200 where reserve.weight > 0 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(reserve.weight == 0)
    }

    @Test func reopeningKeepsTheCloth() async throws {
        let reserve = filled(), keeper = FeltPopoverKeeper(reserve: reserve, rest: .milliseconds(60))
        keeper.closed()
        keeper.opened()
        try await Task.sleep(for: .milliseconds(200))
        #expect(reserve.weight > 0)
    }

    /// Sous le Verre, la réserve est vide : la rendre ne réveille aucune vue.
    @Test func anEmptyReserveIsLeftAlone() {
        let reserve = FeltReserve()
        FeltPopoverKeeper(reserve: reserve).release()
        #expect(reserve.emptied == 0)
    }

    // MARK: - Le bouton maintenu

    /// Sous la feutrine, la vue du système ne dessine que son texte : la pièce est derrière elle.
    @Test func theHeldButtonDrawsOnlyItsLabel() throws {
        func corner(isFelt: Bool) throws -> CGFloat {
            let button = HoldButtonNSView(frame: NSRect(x: 0, y: 0, width: 280, height: 40))
            button.isFelt = isFelt
            let image = try #require(button.bitmapImageRepForCachingDisplay(in: button.bounds))
            button.cacheDisplay(in: button.bounds, to: image)
            return try #require(image.colorAt(x: 40, y: image.pixelsHigh / 2)).alphaComponent
        }
        #expect(try corner(isFelt: true) == 0)
        #expect(try corner(isFelt: false) > 0)
    }
}
#endif
