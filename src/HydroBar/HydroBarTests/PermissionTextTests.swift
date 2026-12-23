//
//  PermissionTextTests.swift
//  HydroBarTests
//
//  iOS ferme l'app qui touche à une donnée protégée sans avoir dit pourquoi.
//  Les textes de l'iPhone, relus depuis les sources.
//

import Foundation
import Testing

@Suite(.enabled(if: SourceCatalog.isReadable)) struct PermissionTextTests {
    /// La dernière sert à « Partager », puis « Enregistrer l'image ».
    @Test(arguments: ["NSHealthShareUsageDescription", "NSHealthUpdateUsageDescription",
                      "NSLocationWhenInUseUsageDescription", "NSPhotoLibraryAddUsageDescription"])
    func everyPermissionIsExplainedInNineLanguages(key: String) throws {
        let plist = try Data(contentsOf: SourceCatalog.root.appendingPathComponent("HydroBariOS/Info.plist"))
        let info = try #require(try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any])
        // L'anglais est dans Info.plist, les 8 autres langues dans le catalogue.
        #expect((info[key] as? String)?.isEmpty == false)
        let strings = SourceCatalog.strings("HydroBariOS/InfoPlist.xcstrings")
        for language in SourceCatalog.languages {
            #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
        }
    }
}
