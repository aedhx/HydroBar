//
//  KnowledgeSearchMacTests.swift
//  HydroBarTests
//
//  La recherche des réglages et la phrase du journal, dans une vraie fenêtre
//  jamais montrée : la frappe filtre les fiches et remplit le formulaire, et
//  rien ne dépasse. Images avec `TEST_RUNNER_HB_CARDS_DIR=<dossier>`.
//

#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct KnowledgeSearchMacTests {
    /// Une vue dans sa fenêtre, à la largeur de l'app.
    @MainActor private final class Screen {
        let window: NSWindow, host: NSView, width: CGFloat

        init(_ view: some View, width: CGFloat, dark: Bool = false) {
            self.width = width
            host = NSHostingView(rootView: view.frame(width: width).fixedSize(horizontal: false, vertical: true).padding(16))
            window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width + 32, height: 600), styleMask: [.borderless], backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.contentView = host
            layout()
        }

        func layout() {
            window.setContentSize(host.fittingSize)
            host.layoutSubtreeIfNeeded()
        }

        var fields: [NSTextField] {
            func all(_ view: NSView) -> [NSTextField] { ((view as? NSTextField).map { [$0] } ?? []) + view.subviews.flatMap(all) }
            return all(host).filter(\.isEditable)
        }

        var datePicker: NSDatePicker? {
            func all(_ view: NSView) -> [NSDatePicker] { ((view as? NSDatePicker).map { [$0] } ?? []) + view.subviews.flatMap(all) }
            return all(host).first
        }

        /// Remplace le texte du champ, sans prendre le clavier : SwiftUI partage
        /// un seul éditeur entre les fenêtres, et d'autres tests y tapent en même temps.
        func type(_ text: String, in field: NSTextField) throws {
            field.stringValue = text
            let delegate = try #require(field.delegate)
            delegate.controlTextDidChange?(Notification(name: NSControl.textDidChangeNotification, object: field))
        }

        func wait(_ duration: Duration = .milliseconds(200)) async throws {
            try await Task.sleep(for: duration)
            layout()
        }

        /// Attend `isDone`, quelle que soit la charge de la machine.
        func wait(until isDone: () -> Bool) async throws {
            for _ in 0..<60 where !isDone() { try await wait(.milliseconds(100)) }
        }

        /// Le popover se ferme : le champ perd le clavier, et la vue quitte sa fenêtre sans perdre son état.
        func close() async throws {
            for field in fields { field.delegate?.controlTextDidEndEditing?(Notification(name: NSControl.textDidEndEditingNotification, object: field)) }
            window.contentView = NSView()
            try await Task.sleep(for: .milliseconds(200))
        }

        func reopen() async throws {
            window.contentView = host
            try await wait()
        }

        /// Entrée, hors de tout champ : l'événement passe par la file, comme une vraie touche.
        func pressReturn(isRepeat: Bool) throws {
            let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                      windowNumber: window.windowNumber, context: nil, characters: "\r", charactersIgnoringModifiers: "\r",
                                                      isARepeat: isRepeat, keyCode: 36))
            NSApp.postEvent(event, atStart: true)
            let sent = try #require(NSApp.nextEvent(matching: .keyDown, until: .now, inMode: .default, dequeue: true))
            #expect(sent.isARepeat == isRepeat && ReturnKey.isHeld == isRepeat)
            _ = window.performKeyEquivalent(with: sent)
        }

        func write(_ name: String) throws {
            let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            window.effectiveAppearance.performAsCurrentDrawingAppearance {
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
                NSColor.windowBackgroundColor.setFill()
                host.bounds.fill()
                NSGraphicsContext.restoreGraphicsState()
                host.cacheDisplay(in: host.bounds, to: image)
            }
            try CardPNG.write(try #require(image.cgImage), name)
        }
    }

    private static let isFrench = HydrationManager.textLanguage == "fr"
    private let phrase = isFrench ? "un café de 25 cl ce matin" : "a 25 cl coffee this morning"
    /// 15 h aujourd'hui, quelle que soit l'heure : « ce matin » est passé.
    private let afternoon = Calendar.current.date(bySettingHour: 15, minute: 0, second: 0, of: Date()) ?? Date()
    private let chestPain = isFrench ? "j'ai mal à la poitrine" : "I have chest pain"

    // MARK: La recherche

    @Test func typingFiltersTheCards() async throws {
        let screen = Screen(KnowledgeSearchCards(goalSuggestionsOff: false), width: 420)
        let field = try #require(screen.fields.first), everything = screen.host.fittingSize.height
        try screen.write("recherche-vide")
        for (text, name) in [(Self.isFrench ? "café" : "coffee", "resultats"), (Self.isFrench ? "capitale du Pérou" : "capital of Peru", "sans-resultat"),
                             (chestPain, "alerte"), (Self.isFrench ? "je veux mourir" : "I want to die", "detresse")] {
            try screen.type(text, in: field)
            try await screen.wait(.milliseconds(700))
            try screen.write("recherche-\(name)")
            if name == "resultats" { #expect(screen.host.fittingSize.height < everything) }
            if name == "sans-resultat" { #expect(screen.host.fittingSize.height > everything) }
            #expect(field.stringValue == text)
        }
        // Vidé, tout revient.
        try screen.type("", in: field)
        try await screen.wait(.milliseconds(700))
        #expect(screen.host.fittingSize.height == everything)
    }

    @Test func everyAlertKeepsTheWidth() {
        func width(_ view: some View) -> CGFloat {
            NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 264, height: CGFloat.greatestFiniteMagnitude)).width
        }
        for number in ["112", nil] {
            for alert in [HealthAlert.emergency, .distress, .medical] { #expect(width(HealthAlertView(alert: alert, number: number)) <= 264) }
            #expect(width(EmergencyLine(number: number)) <= 264)
        }
    }

    // MARK: La phrase

    @Test func aPhraseFillsTheFormAndLogsNothing() async throws {
        let manager = HydrationManager.shared, count = manager.log.events.count
        for dark in [false, true] {
            // Le popover, moins ses marges.
            let screen = Screen(PastDrinkForm(manager: manager, now: { afternoon }, onDone: {}), width: 280, dark: dark)
            try await screen.wait()
            let suffix = dark ? "-sombre" : ""
            try screen.write("formulaire-vide\(suffix)")
            let fields = screen.fields
            try #require(fields.count == 2)
            let amount = NumberInput.fieldText(manager.selectedUnit.fromMl(250), fractionDigits: manager.selectedUnit.inputFractionDigits)
            try screen.type("99", in: fields[1])
            try await screen.wait(.milliseconds(50))
            try screen.type(phrase, in: fields[0])
            try await screen.wait { fields[1].stringValue == amount }
            #expect(fields[1].stringValue == amount && fields[0].stringValue == phrase)
            try screen.write("formulaire-rempli\(suffix)")
            // Une urgence ne change rien au formulaire.
            try screen.type("99", in: fields[1])
            try screen.type(chestPain, in: fields[0])
            try await screen.wait(.milliseconds(1400))
            #expect(fields[1].stringValue == "99")
            try screen.write("formulaire-alerte\(suffix)")
            try screen.type("blabla", in: fields[0])
            try await screen.wait(.milliseconds(1400))
            #expect(fields[1].stringValue == "99")
            try screen.write("formulaire-refus\(suffix)")
            #expect(screen.host.fittingSize.width == 312)
        }
        #expect(manager.log.events.count == count)
    }

    /// Le popover fermé oublie tout le formulaire, pas seulement la phrase.
    @Test func aClosedFormStartsAfresh() async throws {
        let screen = Screen(PastDrinkForm(manager: .shared, now: { afternoon }, onDone: {}), width: 280)
        try await screen.wait()
        let amount = screen.fields[1].stringValue, height = screen.host.fittingSize.height
        for text in [phrase, "blabla"] {
            try screen.type("99", in: screen.fields[1])
            try await screen.wait(.milliseconds(50))
            try screen.type(text, in: screen.fields[0])
            try await screen.wait { text == phrase ? screen.fields[1].stringValue != "99" : screen.host.fittingSize.height > height }
            try screen.type("99", in: screen.fields[1])
            try await screen.close()
            try await screen.reopen()
            #expect(screen.fields.map(\.stringValue) == ["", amount], "\(text)")
            #expect(screen.host.fittingSize.height == height, "\(text)")
        }
    }

    /// Sans phrase, une saisie à la main survit comme avant la phrase : la date reste, la quantité revient.
    @Test func aClosedFormKeepsWhatWasSetByHand() async throws {
        let screen = Screen(PastDrinkForm(manager: .shared, now: { afternoon }, onDone: {}), width: 280)
        try await screen.wait()
        let amount = screen.fields[1].stringValue, opened = try #require(screen.datePicker).dateValue
        let chosen = Calendar.current.date(byAdding: .day, value: -3, to: opened) ?? opened
        func choose() async throws {
            let picker = try #require(screen.datePicker)
            picker.dateValue = chosen
            picker.sendAction(picker.action, to: picker.target)
            try await screen.wait()
        }
        try await choose()
        try screen.type("99", in: screen.fields[1])
        try await screen.close()
        try await screen.reopen()
        #expect(abs(try #require(screen.datePicker).dateValue.timeIntervalSince(chosen)) < 60 && screen.fields[1].stringValue == amount)
        // Une phrase tapée, même effacée après avoir rempli : tout repart à neuf.
        for clears in [false, true] {
            try screen.type(phrase, in: screen.fields[0])
            try await screen.wait { screen.fields[1].stringValue != amount }
            if clears { try screen.type("", in: screen.fields[0]) }
            try await choose()
            try await screen.close()
            try await screen.reopen()
            #expect(abs(try #require(screen.datePicker).dateValue.timeIntervalSince(chosen)) > 86_400, "\(clears)")
        }
    }

    /// La quantité changée pendant que la phrase attend d'être lue reste.
    @Test func whatIsTypedWhileThePhraseWaitsStays() async throws {
        let screen = Screen(PastDrinkForm(manager: .shared, now: { afternoon }, onDone: {}), width: 280)
        try await screen.wait()
        let opened = try #require(screen.datePicker).dateValue
        try screen.type(phrase, in: screen.fields[0])
        try await screen.wait(.milliseconds(100))
        try screen.type("33", in: screen.fields[1])
        // La phrase est lue : son heure est choisie.
        let isRead = { abs(screen.datePicker?.dateValue.timeIntervalSince(opened) ?? 0) > 90 }
        try await screen.wait(until: isRead)
        try await screen.wait()
        #expect(isRead() && screen.fields[1].stringValue == "33")
    }

    // MARK: Entrée

    /// Tenue, Entrée vient d'un autre geste : elle ne note rien. Une fois, elle ajoute ; jamais après un refus.
    @Test func aHeldReturnNeverAdds() async throws {
        precondition(TestIsolation.home != nil, "Écrirait dans le vrai journal")
        let manager = HydrationManager.shared
        var added: [Double] = [], ended = 0
        let screen = Screen(PastDrinkForm(manager: manager, onAdded: { added.append($0) }, now: { afternoon }, onDone: { ended += 1 }), width: 280)
        try await screen.wait()
        let before = manager.log
        for _ in 0..<3 { try screen.pressReturn(isRepeat: true) }
        #expect(added.isEmpty && ended == 0 && manager.log == before)

        // Refusée, la phrase tient « Ajouter » inactif, Entrée comprise.
        let height = screen.host.fittingSize.height
        try screen.type("blabla", in: screen.fields[0])
        try await screen.wait { screen.host.fittingSize.height > height }
        try screen.pressReturn(isRepeat: false)
        #expect(added.isEmpty && ended == 0)

        // Témoin : effacée, la même touche ajoute, une fois.
        try screen.type("", in: screen.fields[0])
        try await screen.wait { screen.host.fittingSize.height == height }
        let log = manager.journal.log
        defer {
            manager.journal.replaceLog(log, persist: true)
            manager.publishJournal()
        }
        try screen.pressReturn(isRepeat: false)
        #expect(added.count == 1 && ended == 1 && manager.log.events.count == log.events.count + 1)
    }

    /// Lue par « Ajouter » lui-même, la phrase remplit d'abord ; la touche suivante, trop tôt, ne note pas.
    @Test func addingNeverSkipsTheRereading() async throws {
        var added: [Double] = []
        let screen = Screen(PastDrinkForm(manager: .shared, onAdded: { added.append($0) }, now: { afternoon }, onDone: {}), width: 280)
        try await screen.wait()
        try screen.type("99", in: screen.fields[1])
        try await screen.wait(.milliseconds(50))
        try screen.type(phrase, in: screen.fields[0])
        try await screen.wait(.milliseconds(50))
        for _ in 0..<2 { try screen.pressReturn(isRepeat: false) }
        try await screen.wait(.milliseconds(50))
        #expect(added.isEmpty && screen.fields[1].stringValue != "99")
    }
}
#endif
