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

    /// Passer d'un thème à l'autre ne bouge rien, au point près : mêmes marges, mêmes lignes.
    ///
    /// Quatre mesures par page et par thème, toutes notées. L'écart admis est d'un point, et il ne vient pas de nous :
    /// quand la suite entière tourne, SwiftUI donne parfois à un champ de texte la hauteur d'une autre police
    /// (16 pour un champ de 12 points qui en demande 15 ; 23 pour un de 13 points qui en demande 24). « Boisson
    /// oubliée » mesure alors 198 ou 200 au lieu de 199, sous le Verre comme sous la Feutrine (une fois sur vingt).
    /// Un écart de notre fait se verrait sur les commandes, comparées plus bas sans aucune tolérance.
    @Test func thePopoverKeepsItsSize() throws {
        let day = Calendar.current.startOfDay(for: Date()), drinks = ["water", "coffee", "tea", "juice", "water", "soup"]
        let log = manager.journal.log, defaults = UserDefaults.standard, wasExpanded = defaults.object(forKey: TodayLogView.expandedKey)
        // Un journal rempli et ouvert, le temps des mesures, sans rien écrire ni rendre la main.
        manager.journal.replaceLog(IntakeLog(events: drinks.enumerated().map {
            HydrationStore.makeEvent(amountMl: 250, date: day.addingTimeInterval(Double($0.offset)), drink: manager.drink(withID: $0.element))
        }), persist: false)
        defaults.set(true, forKey: TodayLogView.expandedKey)
        defer {
            manager.journal.replaceLog(log, persist: false)
            defaults.set(wasExpanded, forKey: TodayLogView.expandedKey)
        }
        #expect(manager.todayEvents.count == drinks.count)
        func heights(_ page: some View) -> [CGFloat] {
            (0..<4).map { _ in
                let size = size(page)
                #expect(size.width == 320)
                return size.height
            }
        }
        func measure() -> KeyValuePairs<String, [CGFloat]> {
            ["Aujourd'hui": heights(MainView()),
             "statistiques": heights(PopoverPage(StatisticsView(manager: manager, onEditCue: { _ in }, onOpenDay: { _ in }))),
             "un jour": heights(PopoverPage(DayDetailView(manager: manager, day: day, onBack: {}))),
             "boisson oubliée": heights(PopoverPage(PastDrinkForm(manager: manager, day: nil, onAdded: { _ in }, onDone: {}))),
             "déclic": heights(PopoverPage(HabitCueEditorMac(manager: manager, draft: .constant(manager.habitCueDraft()), onClose: {})))]
        }
        let tolerance: CGFloat = 1
        for (glass, felt) in zip(with(.glass, measure), with(.felt, measure)) {
            let all = glass.value + felt.value
            #expect(try #require(all.min()) > 100 && #require(all.max()) - #require(all.min()) <= tolerance,
                    "\(glass.key) : Verre \(glass.value), Feutrine \(felt.value)")
        }
    }

    /// Les commandes taillées dans la feutrine ont la hauteur de celles du système.
    @Test func theControlsKeepTheirHeight() {
        func heights(_ style: CardStyle) -> [String: CGFloat] {
            func height(_ view: some View) -> CGFloat {
                size(view.environment(\.isFelt, style == .felt).environment(\.cardStyle, style)).height
            }
            func button(_ label: some View) -> some View {
                Group {
                    if style == .felt { Button {} label: { label }.buttonStyle(FeltPopoverButtonStyle()) } else { Button {} label: { label } }
                }
            }
            func label(_ symbol: String) -> some View { Label("Partager", systemImage: symbol) }
            // Toutes les icônes des boutons du popover : chacune a sa hauteur.
            let icons = ["square.and.arrow.up", "doc.on.doc", "pencil", "plus", "checkmark"].flatMap { symbol in
                [("\(symbol), petit", height(button(label(symbol)).controlSize(.small))), (symbol, height(button(label(symbol))))]
            }
            let others = ["petit": height(button(Text(verbatim: "Boire")).controlSize(.small)), "normal": height(button(Text(verbatim: "Boire"))),
                    "champ": height(TextField("", text: .constant("20")).popoverField().frame(width: 70)),
                    "petit texte": height(TextField("", text: .constant("20")).popoverField().font(Theme.Font.callout).frame(width: 70))]
            return others.merging(icons) { $1 }
        }
        let glass = heights(.glass), felt = heights(.felt)
        for (name, height) in glass { #expect(felt[name] == height, "\(name)") }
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

    /// Pendant qu'une hauteur s'anime, la fenêtre dépasse le contenu : le ciel est toujours derrière, sans image de plus.
    @Test func theSkyReachesPastTheContent() throws {
        func weight() -> Int { FeltReserve.shared.weight }
        for dark in [false, true] {
            let sky = (dark ? FeltPalette.night : .day).sky
            let page = Color.clear.frame(width: 320, height: 200).modifier(PopoverGround()).environment(\.isFelt, true).environment(\.cardStyle, .felt)
            _ = try ScreenPixels(page, dark: dark, scale: 1)
            let before = weight()
            let pixels = try ScreenPixels(page.padding(.vertical, 700).padding(.horizontal, 20), dark: dark, scale: 1)
            for (x, y) in [(CGFloat(180), CGFloat(5)), (180, 600), (180, 1000), (180, 1595), (5, 800), (355, 5)] {
                let color = pixels.color(x, y)
                #expect(color.w == 255, "\(x), \(y), nuit \(dark)")
                for (channel, wanted) in zip([color.x, color.y, color.z], sky.channels) {
                    #expect(abs(Double(channel) - wanted * 255) < 30, "\(x), \(y), nuit \(dark)")
                }
            }
            #expect(weight() == before)
        }
    }

    // MARK: - Changer de thème

    /// Le thème change sous une saisie en cours : la vue reste la même, avec tout ce qu'elle tient.
    @Test func anotherThemeKeepsWhatIsTyped() {
        final class Born { var tokens: [UUID] = [] }
        struct Draft: View {
            let born: Born
            @State private var token = UUID()
            var body: some View {
                born.tokens.append(token)
                return Text(verbatim: "Saisie").frame(width: 100, height: 40)
            }
        }
        struct Page: View {
            let born: Born, isFelt: Bool
            var body: some View {
                Draft(born: born).id(1).modifier(PopoverPlate()).modifier(PopoverCard()).modifier(PopoverGround()).environment(\.isFelt, isFelt)
            }
        }
        let born = Born(), host = NSHostingView(rootView: Page(born: born, isFelt: false))
        for isFelt in [false, true, false] {
            host.rootView = Page(born: born, isFelt: isFelt)
            host.layoutSubtreeIfNeeded()
            _ = host.fittingSize
        }
        #expect(Set(born.tokens).count == 1)
    }

    /// Sous la Feutrine, le popover a l'apparence de l'app et la suit ; sous le Verre, le système décide.
    @Test func thePopoverFollowsTheApp() {
        let popover = NSPopover(), before = NSApp.appearance
        let appearance = PopoverAppearance(popover)
        defer { NSApp.appearance = before }
        with(.felt) {
            for name in [NSAppearance.Name.darkAqua, .aqua, .darkAqua] {
                NSApp.appearance = NSAppearance(named: name)
                // Sans rien demander : c'est le changement de l'app qui est suivi.
                #expect(popover.appearance?.name == name)
            }
        }
        with(.glass) {
            appearance.refresh()
            #expect(popover.appearance == nil)
        }
    }

    // MARK: - Le bilan d'un défi

    /// « Recommencer », « En choisir un autre » et « Fermer » entiers, dans la carte de 256 points et dans chaque langue.
    @Test func theSummaryButtonsFit() throws {
        for language in ["fr", "en", "de", "es", "it", "pt", "nl", "ja", "zh-Hans"] {
            var widths: [CGFloat] = []
            for style in [CardStyle.glass, .felt] {
                let row = ChallengeSummaryButtons {} onClose: {} chooser: { label in Menu { Button("Défi") {} } label: { label } }
                    .controlSize(.small)
                    .environment(\.locale, Locale(identifier: language)).environment(\.isFelt, style == .felt).environment(\.cardStyle, style)
                widths.append(size(row).width)
                let pixels = try ScreenPixels(row.frame(width: 256, alignment: .leading).padding(.trailing, 60), dark: false,
                                              png: "18-boutons-\(language)-\(style.rawValue)")
                #expect(try #require(pixels.lastInkedColumn) <= 258, "\(language), \(style)")
                #expect(size(row.frame(width: 256)).height <= 56, "\(language), \(style) : deux lignes au plus")
            }
            #expect(widths.allSatisfy { $0 > 120 }, "\(language) : \(widths)")
        }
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
        for _ in 0..<3000 where reserve.weight > 0 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(reserve.weight == 0)
    }

    @Test func reopeningKeepsTheCloth() async throws {
        let reserve = filled(), keeper = FeltPopoverKeeper(reserve: reserve, rest: .milliseconds(60))
        keeper.closed()
        keeper.opened()
        try await Task.sleep(for: .milliseconds(200))
        #expect(reserve.weight > 0)
    }

    /// La vignette des Réglages dessine de la feutrine même sous le Verre : partie, elle la rend. Le popover, lui, garde la sienne.
    @Test func thePreviewGivesItsClothBack() async throws {
        let reserve = filled(), keeper = FeltPopoverKeeper(reserve: reserve, rest: .milliseconds(30))
        keeper.opened()
        keeper.previewClosed(isFelt: true)
        #expect(reserve.weight > 0, "le popover est ouvert")
        keeper.closed()
        keeper.previewClosed(isFelt: true)
        #expect(reserve.weight > 0, "il vient de se fermer")
        keeper.previewClosed(isFelt: false)
        #expect(reserve.weight == 0, "sous le Verre")
        let other = filled()
        FeltPopoverKeeper(reserve: other).previewClosed(isFelt: true)
        #expect(other.weight == 0, "rien d'ouvert")
    }

    /// Après une alerte mémoire, l'objectif ne se prépare plus tout seul : au prochain retour à l'écran.
    @Test func aMemoryWarningPreparesNothing() async throws {
        let size = FeltRingSize(diameter: 77, thickness: 7), tones = FeltPalette.day.ringTones(for: .ocean, isGoalReached: true)
        let key = FeltKey.ring(.roll(edge: tones.edge?.hex), size, tone: tones.tube.hex, scale: 2)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 50, height: 50), styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Color.clear.frame(width: 50, height: 50)
            .modifier(FeltGoalPreparation(size: size, theme: .ocean)).environment(\.displayScale, 2).environment(\.colorScheme, .light))
        window.contentView?.layoutSubtreeIfNeeded()
        for _ in 0..<600 where !FeltReserve.shared.holds(key) { try await Task.sleep(for: .milliseconds(50)) }
        #expect(FeltReserve.shared.holds(key))
        autoreleasepool { FeltReserve.shared.release() }
        try await Task.sleep(for: .milliseconds(1800))
        #expect(!FeltReserve.shared.holds(key))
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
