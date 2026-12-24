import Foundation
import Testing
@testable import HydroBar

/// Dans une ligne sable des Réglages, `.secondary` ne ferait que 3,9:1 : une note y prend
/// `settingsNote()`, `toggleNote()` ou `Theme.label2`. Toutes les vues que les pages des Réglages
/// posent sont relues ici, même celles d'un autre fichier.
struct SettingsGreysTests {
    /// Les gris permis : ni un texte, ni la seule marque d'une information.
    private static let allowed: Set<String> = [
        // Le chevron d'une ligne, celui du système aussi est pâle.
        "DrinksSettingsForm.swift: .foregroundStyle(.tertiary)",
        // L'image d'une icône introuvable.
        "AppearanceSettingsForm.swift: .fill(Color.secondary.opacity(0.3))",
        // Des symboles à choisir, à 3:1.
        "DrinkEditor.swift: .foregroundStyle(isSelected ? tintColor : Color.secondary)",
        // Là où le gris des notes est choisi.
        "SettingsForm.swift: return isToggle ? AnyShapeStyle(.foreground) : AnyShapeStyle(.secondary)",
    ]
    /// Un écran plein, posé hors du formulaire, avec son propre thème.
    private static let ownScreens: Set<String> = ["DrinkingGlassView"]

    @Test(.enabled(if: SourceCatalog.isReadable))
    func noSettingsPageUsesTheSystemGrey() throws {
        var sources: [String: String] = [:], home: [String: String] = [:]
        for folder in ["HydroBariOS", "HydroBarUI", "HydroBarBrand"] {
            let root = SourceCatalog.root.appendingPathComponent(folder)
            for case let file as URL in FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) ?? .init()
            where file.pathExtension == "swift" {
                let code = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
                    .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.hasPrefix("//") }.joined(separator: "\n")
                sources[file.lastPathComponent] = code
                for match in code.matches(of: /(?:struct|enum) (\w+)[^\n]*: [^\n]*\b(?:View|ViewModifier|CaseIterable)\b/.wordBoundaryKind(.simple)) {
                    home[String(match.1)] = file.lastPathComponent
                }
            }
        }
        // `.simple` : sinon `secondary.opacity` et `ThemeText.title` comptent pour un seul mot.
        // Des pages à ce qu'elles posent, de proche en proche.
        var waiting = sources.filter { $0.value.contains("SettingsForm {") }.map(\.key), seen = Set(waiting)
        #expect(waiting.count >= 16)
        while let file = waiting.popLast() {
            for match in try #require(sources[file]).matches(of: /\b([A-Z]\w+)\b/.wordBoundaryKind(.simple)) {
                let name = String(match.1)
                guard !Self.ownScreens.contains(name), let next = home[name], seen.insert(next).inserted else { continue }
                waiting.append(next)
            }
        }
        #expect(seen.isSuperset(of: ["PackLockBadge.swift", "HourRangePicker.swift", "ValidatedNumberField.swift", "SyncSettingsSection.swift"]))
        var greys: Set<String> = []
        for file in seen {
            for line in try #require(sources[file]).split(separator: "\n")
            where line.contains(/\.(?:secondary|tertiary|quaternary|gr[ae]y)\b/.wordBoundaryKind(.simple)) {
                greys.insert("\(file): \(line)")
            }
        }
        #expect(greys.subtracting(Self.allowed).sorted() == [], "\(seen.count) fichiers relus")
        #expect(Self.allowed.subtracting(greys).sorted() == [], "à retirer de la liste")
    }
}
