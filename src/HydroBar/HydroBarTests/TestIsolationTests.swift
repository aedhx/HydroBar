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

    /// Ce qui arrête l'hôte avant toute écriture : un fichier de réglages ou un
    /// Application Support hors du dossier de remplacement, liens résolus.
    @Test func filesOutsideTheReplacementFolderAreRefused() throws {
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appendingPathComponent("TestIsolationTests.\(UUID().uuidString)", isDirectory: true)
        defer { try? manager.removeItem(at: root) }
        let home = root.appendingPathComponent("home", isDirectory: true)
        let support = home.appendingPathComponent("Library/Application Support", isDirectory: true)
        let outside = root.appendingPathComponent("home-real", isDirectory: true)
        for folder in [support, outside] { try manager.createDirectory(at: folder, withIntermediateDirectories: true) }
        let settings = home.appendingPathComponent("app.plist")

        #expect(!TestIsolation.areInside(home, settingsFile: settings, support: support), "fichier de réglages absent")
        try Data().write(to: settings)
        #expect(TestIsolation.areInside(home, settingsFile: settings, support: support))
        // Un nom qui commence pareil n'est pas le même dossier.
        #expect(!TestIsolation.areInside(home, settingsFile: settings, support: outside))

        // Le même dossier par un lien, puis un lien qui en sort.
        let alias = root.appendingPathComponent("alias")
        try manager.createSymbolicLink(at: alias, withDestinationURL: home)
        #expect(TestIsolation.areInside(alias, settingsFile: settings, support: support))
        let escape = home.appendingPathComponent("escape")
        try manager.createSymbolicLink(at: escape, withDestinationURL: outside)
        #expect(!TestIsolation.areInside(home, settingsFile: settings, support: escape))
    }
}
