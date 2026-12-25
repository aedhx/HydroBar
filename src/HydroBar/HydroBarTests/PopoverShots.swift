//
//  PopoverShots.swift
//  HydroBarTests
//
//  Le popover du Mac et les Réglages, état par état, dans des fenêtres jamais
//  montrées : la preuve que le Verre n'a pas changé, et les images de la
//  Feutrine. Seulement à la demande :
//  `TEST_RUNNER_HB_POPOVER=1 TEST_RUNNER_HB_CARDS_DIR=<dossier>`, avec
//  `TEST_RUNNER_HB_THEME=glass|felt`.
//

#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import HydroBar

/// Une vue dans sa fenêtre jamais montrée, à la taille de son contenu.
@MainActor final class OffscreenWindow {
    let window: NSWindow
    let host: NSView
    private var held: NSEvent?

    init(_ view: some View, dark: Bool, moreContrast: Bool = false) {
        // Le réglage du système ne se lit pas dans la fenêtre : SwiftUI le reçoit à part.
        host = NSHostingView(rootView: view.environment(\._colorSchemeContrast, moreContrast ? .increased : .standard))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 600), styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: moreContrast ? (dark ? .accessibilityHighContrastDarkAqua : .accessibilityHighContrastAqua)
                                         : dark ? .darkAqua : .aqua)
        window.contentView = host
        window.backgroundColor = .windowBackgroundColor
        layout()
        park()
    }

    init(controller: NSViewController, size: CGSize, dark: Bool) {
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentViewController = controller
        host = controller.view
        window.setContentSize(size)
        host.layoutSubtreeIfNeeded()
        park()
    }

    /// Loin de tous les écrans : personne ne la voit, le système la compose quand même.
    private func park() {
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.setFrameOrigin(NSPoint(x: -20_000, y: -20_000))
        window.orderBack(nil)
    }

    func close() { window.orderOut(nil) }

    func layout() {
        window.setContentSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
    }

    func wait(_ duration: Duration) async throws {
        for _ in 0..<4 {
            try await Task.sleep(for: duration / 4)
            host.layoutSubtreeIfNeeded()
        }
    }

    /// Un appui qui ne se relâche pas : l'image se prend pendant.
    func hold(_ x: CGFloat, _ y: CGFloat, for duration: Duration) async throws {
        let event = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: x, y: host.bounds.height - y), modifierFlags: [],
                                                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        window.sendEvent(event)
        held = event
        try await wait(duration)
    }

    /// Relâché avant de fermer : sinon l'appui continuerait dans l'état suivant.
    func release() {
        guard let held, let event = NSEvent.mouseEvent(with: .leftMouseUp, location: held.locationInWindow, modifierFlags: [], timestamp: held.timestamp + 1,
                                                       windowNumber: held.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 0)
        else { return }
        window.sendEvent(event)
        self.held = nil
    }

    /// Les barres de défilement du réglage « Toujours ».
    func keepScrollers() {
        for scroll in scrolls { scroll.scrollerStyle = .legacy }
        host.layoutSubtreeIfNeeded()
    }

    private var scrolls: [NSScrollView] {
        func all(_ view: NSView) -> [NSScrollView] { ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(all) }
        return all(host)
    }

    /// La page défilée de `distance` points.
    func scroll(by distance: CGFloat) {
        guard let scroll = scrolls.max(by: { $0.frame.height < $1.frame.height }) else { return }
        scroll.contentView.scroll(to: NSPoint(x: 0, y: distance))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    var fields: [NSTextField] {
        func all(_ view: NSView) -> [NSTextField] { ((view as? NSTextField).map { [$0] } ?? []) + view.subviews.flatMap(all) }
        return all(host).filter(\.isEditable)
    }

    func type(_ text: String, in field: NSTextField) {
        field.stringValue = text
        field.delegate?.controlTextDidChange?(Notification(name: NSControl.textDidChangeNotification, object: field))
    }

    /// Un clic à ce point, compté depuis le coin en haut à gauche.
    func click(_ x: CGFloat, _ y: CGFloat) async throws {
        for (type, count) in [(NSEvent.EventType.leftMouseDown, 1), (.leftMouseUp, 1)] {
            let event = try #require(NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: host.bounds.height - y), modifierFlags: [],
                                                        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                                        context: nil, eventNumber: 0, clickCount: count, pressure: 1))
            window.sendEvent(event)
            try await wait(.milliseconds(60))
        }
    }

    /// Ce que le système compose pour cette fenêtre, verre et matériaux compris. `cacheDisplay` ne rend
    /// ni l'un ni l'autre. La fonction n'est plus dans le SDK ; pour ses propres fenêtres, elle sert encore.
    func image() throws -> CGImage { try Self.image(of: window) }

    static func image(of window: NSWindow) throws -> CGImage {
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let symbol = try #require(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage"))
        // La fenêtre seule, sans son cadre, à la résolution de l'écran.
        let image = unsafeBitCast(symbol, to: Capture.self)(.null, 1 << 3, UInt32(window.windowNumber), 1 << 0 | 1 << 3)
        return try #require(image?.takeRetainedValue())
    }
}

@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["HB_POPOVER"] != nil))
@MainActor struct PopoverShots {
    private let manager = HydrationManager.shared
    private let defaults = UserDefaults.standard
    private var isWanted: (String) -> Bool {
        let list = ProcessInfo.processInfo.environment["HB_ONLY"]?.split(separator: ",").map(String.init)
        return { name in list.map { $0.contains { name.hasPrefix($0) } } ?? true }
    }

    /// Le journal des captures à 11 h 20, 75 % de l'objectif ; `share` le remplace par une seule prise d'eau.
    private func seed(share: Double? = nil) {
        for (key, value) in ["HBDrinks": "shots", "HBDrinksAt": "11:20", "HBSync": "off"] { defaults.set(value, forKey: key) }
        defaults.set(ProcessInfo.processInfo.environment["HB_THEME"] ?? "glass", forKey: "appTheme")
        for key in ["HBCoach", CoachLog.key, "todayLogExpanded", ActiveChallenge.key, ChallengeHistory.key, HabitCue.key, "goalBonus", "HBKnowledge"] {
            defaults.removeObject(forKey: key)
        }
        defaults.set(true, forKey: "milestonesSeeded")
        defaults.set(["firstRing", "days7", "days30"], forKey: "celebratedMilestones")
        defaults.set(true, forKey: "supportNudgeShown")
        DashboardQuery().save(to: defaults)
        manager.bottleModeEnabled = false
        manager.selectedUnit = .cl
        manager.applyDrinkDemoIfRequested()
        if let share {
            var log = manager.journal.log
            for event in manager.todayEvents { _ = log.remove(id: event.id, at: Date()) }
            if share > 0 {
                let date = manager.displayedNow.addingTimeInterval(-1800)
                log.add(HydrationStore.makeEvent(amountMl: manager.targetMl * share, date: date, drink: DrinkCatalog.water))
            }
            manager.journal.replaceLog(log, persist: false)
            manager.publishJournal()
        }
        manager.objectWillChange.send()
    }

    private func shoot(_ name: String, _ view: some View, moreContrast: Bool = false, act: (OffscreenWindow) async throws -> Void = { _ in }) async throws {
        guard isWanted(name) else { return }
        for dark in [false, true] {
            let screen = OffscreenWindow(view.environment(\.locale, Locale(identifier: "fr_FR")).environmentObject(SupportStore.shots), dark: dark,
                                         moreContrast: moreContrast)
            try await screen.wait(.milliseconds(1600))
            try await act(screen)
            screen.layout()
            try CardPNG.write(try screen.image(), "\(name)-\(dark ? "nuit" : "jour")")
            screen.release()
            screen.close()
        }
    }

    private var popover: some View { MainView() }

    @Test func today() async throws {
        AppNavigation.shared.popoverScreenHeight = 1600
        seed()
        try await shoot("01-aujourdhui", popover)
        seed(share: 0)
        try await shoot("02-vide", popover)
        seed(share: 1.05)
        try await shoot("03-objectif", popover)
        seed(share: 1.4)
        try await shoot("04-au-dela", popover)
        seed(share: 0.08)
        try await shoot("05-retard", popover)

        seed()
        defaults.set(true, forKey: "todayLogExpanded")
        try await shoot("06-journal", popover)
        try await shoot("07-formulaire", popover) { screen in
            try await screen.click(100, 790)
            try await screen.wait(.milliseconds(600))
        }
        let phrases = [("alerte", "j'ai mal à la poitrine"), ("detresse", "je veux mourir"), ("refus", "blabla"), ("rempli", "un café de 25 cl ce matin")]
        for (name, text) in phrases {
            try await shoot("07-formulaire-\(name)", popover) { screen in
                try await screen.click(100, 790)
                try await screen.wait(.milliseconds(500))
                screen.type(text, in: try #require(screen.fields.first))
                try await screen.wait(.milliseconds(1500))
            }
        }

        seed()
        manager.startChallenge(.noSoda)
        defaults.set("dip", forKey: "HBCoach")
        manager.bottleModeEnabled = true
        manager.acceptGoalBonus(key: "workout:x", amountMl: 400)
        try await shoot("08-cartes", popover) { screen in
            try await screen.click(100, 330)
            try await screen.wait(.milliseconds(400))
        }
        manager.milestones.force(.days7)
        try await shoot("09-jalon", popover)
        manager.milestones.markCelebrated(.days7)
        seed()
        try await shoot("10-remise-a-zero", popover) { screen in
            try await screen.click(160, 634)
            try await screen.wait(.milliseconds(300))
        }
        seed()
        try await shoot("12-tenu", popover) { screen in
            seed()
            try await screen.hold(160, 426, for: .milliseconds(1100))
        }
        try await others()
        seed()
        AppNavigation.shared.popoverScreenHeight = 560
        try await shoot("11-petit-ecran", popover)
        AppNavigation.shared.popoverScreenHeight = 1600
    }

    /// Six touches avec leurs boissons, le jour off, la suggestion de défi, une bulle ; puis « Augmenter le contraste ».
    private func others() async throws {
        seed()
        let presets = manager.quickPresetsRaw, plan = manager.dayPlan
        manager.quickPresets = [.water(200), .water(500), QuickPreset(ml: 250, drinkID: "coffee"), QuickPreset(ml: 330, drinkID: "sparkling"),
                                QuickPreset(ml: 250, drinkID: "tea"), QuickPreset(ml: 300, drinkID: "juice")]
        manager.dayPlan.enabled = true
        manager.setTodayKind(.off)
        manager.showsChallengeSuggestion = true
        try await shoot("13-touches", popover)
        manager.showsChallengeSuggestion = false
        (manager.quickPresetsRaw, manager.dayPlan) = (presets, plan)
        seed()
        if let bubble = caffeineBubble() { try await shoot("14-bulle", bubble) }
        defaults.set(true, forKey: "todayLogExpanded")
        try await shoot("15-contraste", popover, moreContrast: true)
        if let page = focusPage() { try await shoot("17-clavier", page) }
        try await shoot("17-anneaux", popover.environment(\.showsEveryFocusRing, true)) { screen in
            try await screen.click(100, 790)
            try await screen.wait(.milliseconds(600))
        }
        try await shoot("17-anneaux-stats", popover.environment(\.showsEveryFocusRing, true)) { screen in
            AppNavigation.shared.requestView(.statistics)
            try await screen.wait(.milliseconds(1500))
        }
        manager.startChallenge(.noSoda, now: Date().addingTimeInterval(-7 * 86_400))
        try await shoot("18-bilan-defi", popover) { screen in
            try await screen.click(100, 310)
            try await screen.wait(.milliseconds(400))
        }
        seed()
        try await shoot("16-notice", PopoverPage(VStack(alignment: .leading, spacing: 16) {
            ReadOnlyNotice(isUnavailable: true)
            ReadOnlyNotice()
        }))
    }

    /// Le thème ou l'heure change pendant que le popover est ouvert : `50-x` doit être l'image de `51-x`, ouverte après.
    @Test func changes() async throws {
        guard isWanted("50-") else { return }
        AppNavigation.shared.popoverScreenHeight = 1600
        let theme = ProcessInfo.processInfo.environment["HB_THEME"] ?? "glass", other = theme == "felt" ? "glass" : "felt"
        for page in ["jour", "stats", "un-an"] {
            for (number, changesTheme, changesLook) in [("50-theme", true, false), ("50-apparence", false, true), ("51", false, false)] {
                seed()
                defaults.set(true, forKey: "todayLogExpanded")
                DashboardQuery(period: page == "un-an" ? .year : .month).save(to: defaults)
                try await shoot("\(number)-\(page)", popover) { screen in
                    let look = screen.window.appearance
                    if changesTheme { defaults.set(other, forKey: AppTheme.storageKey) }
                    if changesLook { screen.window.appearance = NSAppearance(named: look?.name == .darkAqua ? .aqua : .darkAqua) }
                    if page != "jour" { AppNavigation.shared.requestView(.statistics) }
                    try await screen.wait(.milliseconds(1200))
                    defaults.set(theme, forKey: AppTheme.storageKey)
                    screen.window.appearance = look
                    try await screen.wait(.milliseconds(800))
                    screen.scroll(by: page == "jour" ? 0 : 230)
                    try await screen.wait(.milliseconds(500))
                }
            }
        }
    }

    @Test func statistics() async throws {
        AppNavigation.shared.popoverScreenHeight = 1600
        seed()
        let act: (OffscreenWindow) async throws -> Void = { screen in
            AppNavigation.shared.requestView(.statistics)
            try await screen.wait(.milliseconds(1500))
        }
        try await shoot("20-statistiques", popover, act: act)
        // Une souris branchée : la barre de défilement toujours là, à côté du contenu.
        for (name, distance) in [("19-barre-fixe", CGFloat(0)), ("19-barre-fixe-bas", 230)] {
            try await shoot(name, popover) { screen in
                AppNavigation.shared.requestView(.statistics)
                try await screen.wait(.milliseconds(600))
                screen.keepScrollers()
                try await screen.wait(.milliseconds(1200))
                screen.scroll(by: distance)
                try await screen.wait(.milliseconds(300))
            }
        }
        for period in [DashboardPeriod.week, .month, .year] {
            seed()
            DashboardQuery(period: period).save(to: defaults)
            try await shoot("21-stats-\(period.rawValue)", PopoverPage(StatisticsView(manager: manager, onEditCue: { _ in }, onOpenDay: { _ in })))
        }
        seed()
        DashboardQuery(period: .month, drinkIDs: ["coffee", "tea"], weekdays: DashboardQuery.workdays).save(to: defaults)
        try await shoot("22-stats-filtres", PopoverPage(StatisticsView(manager: manager, onEditCue: { _ in }, onOpenDay: { _ in })))
        seed()
        let day = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
        try await shoot("23-jour", PopoverPage(DayDetailView(manager: manager, day: Calendar.current.startOfDay(for: day), onBack: {})))
        try await shoot("24-declic", PopoverPage(HabitCueEditorMac(manager: manager, draft: .constant(manager.habitCueDraft()), onClose: {})))
    }

    /// « Comprendre » : la recherche, sa réponse d'urgence et la ligne « Urgence médicale ? ».
    @Test func search() async throws {
        seed()
        for (name, text) in [("vide", ""), ("alerte", "j'ai mal à la poitrine"), ("detresse", "je veux mourir")] {
            try await shoot("31-comprendre-\(name)", searchPage()) { screen in
                screen.type(text, in: try #require(screen.fields.first))
                try await screen.wait(.milliseconds(1500))
            }
        }
    }

    @Test func settings() async throws {
        seed()
        for tab in SettingsTab.allCases {
            guard isWanted("30-reglages") else { return }
            for dark in [false, true] {
                let page = SettingsPageController(tab: tab, manager: manager, support: .shots)
                let screen = OffscreenWindow(controller: page, size: CGSize(width: SettingsLayout.pageWidth, height: 500), dark: dark)
                try await screen.wait(.milliseconds(1500))
                screen.window.setContentSize(CGSize(width: SettingsLayout.pageWidth, height: page.contentHeight))
                try await screen.wait(.milliseconds(500))
                try CardPNG.write(try screen.image(), "30-reglages-\(tab.rawValue)-\(dark ? "nuit" : "jour")")
                screen.close()
            }
        }
    }
}

/// Le popover du système, flèche et coins compris, sorti des écrans aussitôt ouvert. Seul, avec
/// `TEST_RUNNER_HB_ONLY=40` : en même temps que les autres clichés, le verre du système sature la pile.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["HB_POPOVER"] != nil))
@MainActor struct RealPopoverShots {
    @Test(arguments: [false, true]) func theArrowIsDressed(dark: Bool) async throws {
        guard ProcessInfo.processInfo.environment["HB_ONLY"] == "40" else { return }
        UserDefaults.standard.set(ProcessInfo.processInfo.environment["HB_THEME"] ?? "glass", forKey: AppTheme.storageKey)
        AppNavigation.shared.popoverScreenHeight = 1600
        let anchor = OffscreenWindow(Color.clear.frame(width: 40, height: 20), dark: dark)
        let popover = NSPopover(), controller = NSHostingController(rootView: MainView().environmentObject(SupportStore.shots))
        controller.sizingOptions = .preferredContentSize
        popover.animates = false
        popover.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        popover.contentViewController = controller
        popover.show(relativeTo: anchor.host.bounds, of: anchor.host, preferredEdge: .minY)
        let window = try #require(controller.view.window)
        window.setFrameOrigin(NSPoint(x: -20_000, y: -20_000))
        try await Task.sleep(for: .milliseconds(1800))
        try CardPNG.write(try OffscreenWindow.image(of: window), "40-fleche-\(dark ? "nuit" : "jour")")
        popover.close()
        anchor.close()
    }
}

extension SupportStore {
    @MainActor static let shots = SupportStore(flavour: .appStore)
}
#endif
