import Foundation
import Testing

/// Aucun catalogue ne garde une espace ordinaire là où le français demande
/// une espace fine insécable.
@Suite struct FrenchSpacingTests {
    private static let catalogs = ["HydroBarShared/Localizable", "HydroBarWidget/Localizable",
                                   "HydroBarIntents/AppShortcuts", "HydroBariOS/InfoPlist",
                                   "HydroBarWatch/Localizable", "HydroBarWatchWidget/Localizable",
                                   "HydroBarWatch/AppShortcuts"]

    @Test(arguments: catalogs) func noPlainSpaceBeforeHighPunctuation(_ name: String) throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(name + ".xcstrings")
        let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: Any])
        let pattern = #"\S (?=[;:?!»]|%%|%(?=$|[\s.,;:!?)»]))|« "#
        var wrong: [String] = []
        for (key, entry) in strings {
            guard let french = ((entry as? [String: Any])?["localizations"] as? [String: Any])?["fr"] else { continue }
            if Self.values(in: french).contains(where: { $0.range(of: pattern, options: .regularExpression) != nil }) {
                wrong.append(key)
            }
        }
        #expect(wrong.sorted() == [])
    }

    private static func values(in node: Any) -> [String] {
        guard let object = node as? [String: Any] else { return [] }
        return object.flatMap { key, item in key == "value" ? [item as? String].compactMap { $0 } : values(in: item) }
    }
}
