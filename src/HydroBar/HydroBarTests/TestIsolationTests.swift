//
//  TestIsolationTests.swift
//  HydroBarTests
//
//  Garde : les tests hébergés dans l'app ne touchent ni aux réglages ni au
//  journal de la personne. Rien n'est écrit tant que l'isolation n'est pas
//  prouvée : un échec ici ne doit rien salir.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct TestIsolationTests {
    /// Le dossier de remplacement, une fois prouvé que `UserDefaults.standard`
    /// s'y trouve. `CFPreferences` n'est pas détourné : il lit les vrais réglages.
    private func isolatedHome() throws -> URL {
        let home = try #require(TestIsolation.home, "Les tests utilisent les vrais réglages de l'app")
        try #require(UserDefaults.standard.string(forKey: TestIsolation.markerKey) == home.path)
        try #require(CFPreferencesCopyAppValue(TestIsolation.markerKey as CFString, kCFPreferencesCurrentApplication) == nil,
                     "Les réglages de remplacement sont les vrais")
        return home
    }

    @Test func standardSettingsAreNotThePersonsOwn() throws {
        let home = try isolatedHome()
        UserDefaults.standard.synchronize()
        let name = try #require(Bundle.main.bundleIdentifier)
        #expect(FileManager.default.fileExists(atPath: home.appendingPathComponent(name + ".plist").path))
    }

    @Test(arguments: [AppGroupStore.suiteName, "TestIsolationTests"])
    func namedSettingsStayInTheReplacementFolder(suite: String) throws {
        let home = try isolatedHome()
        let key = "TestIsolationTests.key"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.set(true, forKey: key)
        defaults.synchronize()
        #expect(UserDefaults(suiteName: suite)?.bool(forKey: key) == true)
        #expect(FileManager.default.fileExists(atPath: home.appendingPathComponent(suite + ".plist").path))
        #expect(CFPreferencesCopyAppValue(key as CFString, suite as CFString) == nil)
        #expect(UserDefaults.standard.object(forKey: key) == nil)

        // Un domaine se relit et se vide aussi par son nom.
        #expect(defaults.persistentDomain(forName: suite)?[key] as? Bool == true)
        defaults.removeObject(forKey: key)
        if suite != AppGroupStore.suiteName { defaults.removePersistentDomain(forName: suite) }
        #expect(defaults.object(forKey: key) == nil)
    }

    @Test @MainActor func journalIsNotThePersonsOwn() throws {
        let home = try isolatedHome().resolvingSymlinksInPath().path
        #expect(HydrationManager.shared.logFile.directory.resolvingSymlinksInPath().path.hasPrefix(home + "/"))
    }
}
