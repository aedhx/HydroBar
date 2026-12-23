//
//  WatchCatalogTests.swift
//  HydroBarTests
//
//  Les textes de la montre. Ses cibles ne compilent pas HydroBarShared : une
//  clé absente de leur propre catalogue s'afficherait en anglais, sans rien
//  casser à la construction.
//

import Testing
import Foundation
@testable import HydroBar

@Suite(.enabled(if: SourceCatalog.isReadable)) struct WatchCatalogTests {
    private static let folders = ["HydroBarWatch", "HydroBarWatchWidget"]
    private static let shortcuts = "HydroBarWatch/AppShortcuts.xcstrings"

    /// Les clés que Core montre au poignet, et le fichier qui les écrit.
    /// Liste tenue à la main : une clé de Core montrée depuis un nouvel endroit s'ajoute ici.
    private static let coreKeys = [
        // Boisson d'une prise en attente, inconnue de l'instantané.
        ("Drink", "HydroBarCore/AppGroupStore.swift"),
        // Refus d'un ajout par Raccourcis.
        ("Invalid or out-of-range amount.", "HydroBarCore/AppGroupStore.swift"),
    ]

    private func catalog(_ folder: String) -> [String: Any] {
        SourceCatalog.strings("\(folder)/Localizable.xcstrings")
    }

    /// Toutes les valeurs d'une langue, pluriels compris.
    private func values(_ node: Any?) -> [String] {
        guard let object = node as? [String: Any] else { return [] }
        return object.flatMap { key, item in key == "value" ? [item as? String ?? ""] : values(item) }
    }

    private func missing(_ strings: [String: Any], key: String) -> [String] {
        guard let entry = strings[key] as? [String: Any] else { return ["\(key) [absente]"] }
        if entry["shouldTranslate"] as? Bool == false { return [] }
        let localizations = entry["localizations"] as? [String: Any] ?? [:]
        return SourceCatalog.languages.compactMap { language in
            let texts = values(localizations[language])
            return texts.isEmpty || texts.contains("") ? "\(key) [\(language)]" : nil
        }
    }

    @Test(arguments: folders)
    func everyKeyIsTranslatedInNineLanguages(_ folder: String) {
        let strings = catalog(folder)
        #expect(!strings.isEmpty)
        let gaps = strings.keys.sorted().flatMap { missing(strings, key: $0) }
        #expect(gaps == [])
    }

    @Test(arguments: folders)
    func everyFrenchTextHasItsThinSpaces(_ folder: String) {
        for (key, entry) in catalog(folder) {
            let localizations = (entry as? [String: Any])?["localizations"] as? [String: Any]
            let wrong = values(localizations?["fr"]).filter { !SourceCatalog.hasFrenchSpacing($0) }
            #expect(wrong == [], "\(key)")
        }
    }

    /// Chaque texte écrit dans le code de la montre est dans son catalogue.
    @Test(arguments: folders)
    func everyTextOfTheCodeIsInTheCatalog(_ folder: String) throws {
        let strings = catalog(folder)
        let keys = try codeKeys(folder)
        if folder == "HydroBarWatch" { #expect(keys.isSuperset(of: ["Undo", "%lld regular days", "Add a Drink", "Open HydroBar on your iPhone to begin."])) }
        let gaps = keys.sorted().flatMap { missing(strings, key: $0) }
        #expect(gaps == [])
    }

    /// Un refus est affiché par Raccourcis ou Siri, qui n'ont pas nos textes :
    /// une clé leur arriverait en anglais. L'app envoie la phrase déjà traduite.
    @Test func theRefusalsLeaveTheAppAlreadyTranslated() {
        let code = SourceCatalog.source("HydroBarWatch/WatchIntents.swift")
        #expect(code.contains("CustomLocalizedStringResourceConvertible"))
        #expect(!code.contains("LocalizedStringResource(\""))
    }

    @Test func theCoreTextsShownOnTheWristAreInTheCatalog() {
        let strings = catalog("HydroBarWatch")
        for (key, file) in Self.coreKeys {
            #expect(SourceCatalog.source(file).contains("\"\(key)\""), "\(key)")
            let gaps = missing(strings, key: key)
            #expect(gaps == [])
        }
    }

    /// Le catalogue de la montre n'a pas ces noms : l'iPhone les envoie traduits.
    @Test func theWatchNeverNamesABuiltInDrinkItself() throws {
        for file in try files("HydroBarWatch") {
            #expect(!SourceCatalog.source(file).contains("DrinkCatalog"), "\(file)")
        }
    }

    /// Les textes déjà dans l'app se disent pareil au poignet.
    @Test(arguments: ["Water", "Drinks", "Undo", "Remove entry", "Streak paused", "Goal reached!", "Drink removed: %@.", "%lld regular days",
                      "Today: %@ of %@ (%lld%%)."])
    func sharedTextsAreWordedAsInTheApp(_ key: String) {
        let watch = (catalog("HydroBarWatch")[key] as? [String: Any])?["localizations"] as? [String: Any]
        let app = (SourceCatalog.strings(SourceCatalog.localizable)[key] as? [String: Any])?["localizations"] as? [String: Any]
        for language in SourceCatalog.languages {
            let onWatch = values(watch?[language]).sorted(), inApp = values(app?[language]).sorted()
            #expect(!onWatch.isEmpty && onWatch == inApp, "\(key) [\(language)]")
        }
    }

    /// Sans touche, la montre cite le bouton de l'iPhone par son nom exact.
    @Test func theEmptyListNamesTheButtonOfTheIPhone() throws {
        let watch = catalog("HydroBarWatch"), app = SourceCatalog.strings(SourceCatalog.localizable)
        let key = "No keys yet. Add some in HydroBar on your iPhone: “Edit Today”."
        for language in SourceCatalog.languages {
            let button = try #require(SourceCatalog.value(app, key: "Edit Today", language: language))
            #expect(SourceCatalog.value(watch, key: key, language: language)?.contains(button) == true, "\(language)")
        }
    }

    // MARK: - Siri

    /// La montre n'accepte que la phrase exacte : elle connaît celles de
    /// l'iPhone qui notent, mot pour mot. La première est celle qu'il cite,
    /// les autres sont des variantes naturelles.
    @Test func theSiriPhrasesOfTheIPhoneWorkOnTheWatch() {
        let watch = SourceCatalog.strings(Self.shortcuts), phone = SourceCatalog.strings(SourceCatalog.appShortcuts)
        #expect(declaredPhrases().first == "Add water in ${applicationName}")
        for key in ["Add water in ${applicationName}", "Log a drink in ${applicationName}"] {
            for language in SourceCatalog.languages {
                let value = SourceCatalog.value(watch, key: key, language: language)
                #expect(value != nil && value == SourceCatalog.value(phone, key: key, language: language), "\(language)")
            }
        }
    }

    @Test func everySiriPhraseNamesTheAppAndIsSaidOnce() {
        let watch = SourceCatalog.strings(Self.shortcuts)
        #expect(watch.count == 5)
        for language in SourceCatalog.languages {
            let phrases = watch.keys.compactMap { SourceCatalog.value(watch, key: $0, language: language) }
            #expect(phrases.count == watch.count && Set(phrases).count == phrases.count, "\(language)")
            #expect(phrases.allSatisfy { $0.contains("${applicationName}") }, "\(language)")
        }
    }

    /// Une phrase absente du catalogue ne serait reconnue qu'en anglais.
    @Test func theCodeDeclaresThePhrasesOfTheCatalog() {
        #expect(declaredPhrases().sorted() == SourceCatalog.strings(Self.shortcuts).keys.sorted())
    }

    private func declaredPhrases() -> [String] {
        SourceCatalog.source("HydroBarWatch/WatchIntents.swift")
            .matches(of: #/"([^"\n]*\\\(\.applicationName\)[^"\n]*)"/#)
            .map { $0.1.replacingOccurrences(of: "\\(.applicationName)", with: "${applicationName}") }
    }

    // MARK: - Lire le code

    private func files(_ folder: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: SourceCatalog.root.appendingPathComponent(folder).path)
            .filter { $0.hasSuffix(".swift") }.map { "\(folder)/\($0)" }
    }

    /// Une valeur glissée dans un texte devient « %lld » : la montre n'y met
    /// que des entiers, le reste passe par `String(format:)`.
    private func codeKeys(_ folder: String) throws -> Set<String> {
        // Espaces ignorées dans une expression sur plusieurs lignes.
        let text = #/
            (?: String\(localized: | LocalizedStringResource\( | \b(?:Text|Label|Button)\(
              | navigationTitle\( | configurationDisplayName\( | description\(
              | accessibility(?:Label|Value|Hint)\(
              | LocalizedStringResource \s* = | IntentDescription\( | shortTitle: )
            \s* "((?:[^"\\]|\\.)*)"
        /#
        var keys = Set<String>()
        for file in try files(folder) {
            for match in SourceCatalog.source(file).matches(of: text) {
                keys.insert(String(match.1).replacing(#/\\\([^)]*\)/#, with: "%lld"))
            }
        }
        return keys
    }
}
