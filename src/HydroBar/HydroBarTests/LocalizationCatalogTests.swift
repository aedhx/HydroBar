//
//  LocalizationCatalogTests.swift
//  HydroBarTests
//
//  Les catalogues de chaînes relus depuis les sources, comme HydratedSumsTests
//  relit le code : traductions présentes et typographie française, sans
//  dépendre de la langue de l'hôte. `SourceCatalog` sert aussi aux autres
//  tests de textes.
//

import Testing
import Foundation
@testable import HydroBar

enum SourceCatalog {
    /// `src/HydroBar`.
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    static let languages = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]
    static let localizable = "HydroBarShared/Localizable.xcstrings"
    static let appShortcuts = "HydroBarIntents/AppShortcuts.xcstrings"

    static var isReadable: Bool {
        FileManager.default.isReadableFile(atPath: root.appendingPathComponent(localizable).path)
    }

    static func strings(_ path: String) -> [String: Any] {
        guard let data = try? Data(contentsOf: root.appendingPathComponent(path)),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = object["strings"] as? [String: Any]
        else { return [:] }
        return strings
    }

    static func value(_ strings: [String: Any], key: String, language: String) -> String? {
        let entry = strings[key] as? [String: Any]
        let localizations = entry?["localizations"] as? [String: Any]
        let unit = (localizations?[language] as? [String: Any])?["stringUnit"] as? [String: Any]
        return unit?["value"] as? String
    }

    /// Chaque ; : ? ! est précédé d'une espace fine insécable (U+202F).
    static func hasFrenchSpacing(_ text: String) -> Bool {
        var previous: Character?
        for character in text {
            if ";:?!".contains(character), previous != "\u{202F}" { return false }
            previous = character
        }
        return true
    }

    static func source(_ path: String) -> String {
        (try? String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)) ?? ""
    }

    /// Une déclaration entière, de sa première ligne à l'accolade fermante de
    /// même retrait ; vide si elle est introuvable.
    static func declaration(_ start: String, in path: String) -> String {
        let lines = source(path).components(separatedBy: "\n")
        guard let first = lines.firstIndex(where: { $0.contains(start) }) else { return "" }
        let end = lines[first].prefix { $0 == " " } + "}"
        guard let last = lines[first...].firstIndex(where: { $0.hasPrefix(end) }) else { return "" }
        return lines[first...last].joined(separator: "\n")
    }

    /// Toutes les sources Swift du projet sauf les tests, relatives à `root`.
    static func appSources() throws -> [String] {
        try FileManager.default.subpathsOfDirectory(atPath: root.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("HydroBarTests/") && !$0.hasPrefix("HydroBarUITests/") }
    }
}

@Suite struct LocalizationCatalogTests {
    static let plateKeys = [
        "One tap is enough. You can change it later in Settings.",
        "7 days with HydroBar",
        "HydroBar is free: if it helps you, you can support it.",
    ]

    @Test func frenchSpacingCheckWorks() {
        #expect(SourceCatalog.hasFrenchSpacing("Gratuit\u{202F}: oui\u{202F}!"))
        #expect(!SourceCatalog.hasFrenchSpacing("Gratuit : oui"))
        #expect(!SourceCatalog.hasFrenchSpacing("Gratuit: oui"))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func plateStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.plateKeys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func oldSupportCardStringsAreGone() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        #expect(strings["You've been drinking regularly for 7 days. HydroBar is free: if it helps you, you can support it."] == nil)
        #expect(strings["No thanks"] == nil)
        #expect(strings["No Thanks"] != nil)
    }

    /// Les deux plaques passent par le composant commun (spec § 7 a).
    @Test(.enabled(if: SourceCatalog.isReadable))
    func reasonAndSupportPlatesUseThePlateView() {
        for file in ["HydroBariOS/UsageReasonPrompt.swift", "HydroBariOS/SupportNudgeCard.swift"] {
            let source = SourceCatalog.source(file)
            #expect(source.contains("PlateView("), "\(file)")
            #expect(!source.contains("Theme.presetFill"), "\(file)")
        }
    }

    /// Le pack ne débloque pas la même chose partout : sur le Mac, des couleurs et
    /// des icônes de barre des menus ; les fonds n'existent que sur l'iPhone.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theSupportPageNamesWhatThePackUnlocksThere() {
        #expect(!SourceCatalog.source("HydroBar/SupportSettingsPage.swift").contains("wallpapers"))
        #expect(SourceCatalog.source("HydroBariOS/SupportSettingsForm.swift").contains("unlocks colours, wallpapers and icons."))
        let intro = "HydroBar is free, with no ads or subscription. The support pack helps pay for the Apple membership and the tools, "
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for language in SourceCatalog.languages {
            let mac = SourceCatalog.value(strings, key: intro + "and unlocks colours and menu bar icons.", language: language)
            #expect(mac?.isEmpty == false, "\(language)")
            #expect(mac != SourceCatalog.value(strings, key: intro + "and unlocks colours, wallpapers and icons.", language: language), "\(language)")
        }
    }

    /// Un verbe sur le bouton d'une boisson perso : « Modifier », pas le nom du
    /// menu Édition, que la clé « Edit » traduit.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theCustomDrinkButtonIsAVerb() {
        #expect(!SourceCatalog.source("HydroBar/DrinksSettingsPage.swift").contains("localized: \"Edit\""))
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        #expect(SourceCatalog.value(strings, key: "drinks.edit", language: "fr") == "Modifier")
        #expect(SourceCatalog.value(strings, key: "Edit", language: "fr") == "Édition")
        for language in SourceCatalog.languages {
            #expect(SourceCatalog.value(strings, key: "drinks.edit", language: language) != nil, "\(language)")
        }
    }

    /// Les trois libellés relevés à la relecture de la fiche : en espagnol, un seul
    /// verbe pour ajouter ; en japonais, « À propos » a un sujet ; en néerlandais,
    /// « raccourcis » ne redit pas « clavier ».
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theWordsOfTheMenuAreTheUsualOnes() {
        for path in [SourceCatalog.localizable, SourceCatalog.appShortcuts, "HydroBarWidget/Localizable.xcstrings"] {
            #expect(!SourceCatalog.source(path).lowercased().contains("agreg"), "\(path)")
        }
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        #expect(SourceCatalog.value(strings, key: "Hold to Add", language: "es") == "Mantener para añadir")
        #expect(SourceCatalog.value(strings, key: "About", language: "ja") == "HydroBarについて")
        #expect(SourceCatalog.value(strings, key: "Keyboard Shortcuts", language: "nl") == "Sneltoetsen")
    }

    /// Le widget n'est pas dans la cible de test : on relit sa source. Un gris
    /// opaque y brille dans le noir, et le rendu teinté le remplit de couleur.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theWidgetHasNoOpaqueGrey() {
        let source = SourceCatalog.source("HydroBarWidget/HydroBarWidget.swift")
        #expect(source.contains("WidgetShade.track"))
        #expect(!source.contains("Color(white:"))
        // En teinté, la quantité sous le pourcentage prend sa couleur : iPhone, puis Mac.
        #expect(source.contains("renderingMode == .accented ? Brand.labelOnDark : Brand.labelOnDark2"))
        #expect(source.contains("renderingMode == .accented ? .primary : .secondary"))
    }
}
