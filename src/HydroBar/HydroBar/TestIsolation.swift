//
//  TestIsolation.swift
//  HydroBar
//
//  Les tests tournent dans l'app Mac : sans ce fichier, ils liraient et
//  écriraient les réglages et le journal de la personne. Dans l'hôte des
//  tests seulement, tout part dans un dossier temporaire.
//
//  Pourquoi ici et pas dans le schéma : `CFFIXED_USER_HOME` déplace bien
//  Application Support et les caches, mais pas les réglages, que cfprefsd
//  écrit toujours dans le vrai ~/Library/Preferences. Un domaine nommé par un
//  chemin absolu, lui, va dans le fichier de ce chemin : les noms de domaine
//  sont donc remplacés par des chemins, `UserDefaults.standard` compris.
//

#if DEBUG
import Foundation
import ObjectiveC

enum TestIsolation {
    /// Écrite dans les réglages de remplacement ; le test garde la cherche.
    static let markerKey = "HBTestIsolation"

    /// Le dossier de ce lancement, `nil` hors des tests.
    private(set) static var home: URL?
    private static var standard: UserDefaults?

    /// À appeler avant toute lecture de réglage. Ne fait rien hors des tests.
    static func startIfHostingTests() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil, home == nil else { return }
        let parent = FileManager.default.temporaryDirectory.appendingPathComponent("HydroBar.testHomes", isDirectory: true)
        removeFinishedRuns(in: parent)
        let home = parent.appendingPathComponent("\(getpid())", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        } catch {
            fatalError("Pas de dossier pour isoler les tests : \(error)")
        }
        Self.home = home
        setenv("CFFIXED_USER_HOME", home.path, 1)
        redirectDefaults()

        guard let defaults = UserDefaults(suiteName: nil) else { fatalError("Réglages de remplacement refusés") }
        standard = defaults
        stopUnlessIsolated(marking: defaults, with: home.path)
        // Réglages vides : sans cela, la fenêtre d'accueil s'ouvrirait à chaque passage.
        defaults.set(true, forKey: OnboardingGate.completedKey)
    }

    /// Aucun test ne tourne sur les vrais réglages : la marque doit se relire
    /// dans `UserDefaults.standard` et manquer dans les vrais, que
    /// `CFPreferences`, non détourné, lit toujours. Le fichier de réglages et
    /// Application Support, où va le journal, doivent être dans le dossier du
    /// lancement. Sinon la marque est retirée avant l'arrêt.
    private static func stopUnlessIsolated(marking defaults: UserDefaults, with mark: String) {
        defaults.set(mark, forKey: markerKey)
        defaults.synchronize()
        let app = kCFPreferencesCurrentApplication
        CFPreferencesAppSynchronize(app)
        let isInRealSettings = CFPreferencesCopyAppValue(markerKey as CFString, app) != nil
        let home = URL(fileURLWithPath: mark, isDirectory: true)
        // Créé s'il manque : un lien ne se résout que dans un dossier qui existe.
        let support = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                   appropriateFor: nil, create: true)
        if !isInRealSettings, UserDefaults.standard.string(forKey: markerKey) == mark,
           let settings = path(for: nil), let support,
           areInside(home, settingsFile: URL(fileURLWithPath: settings as String + ".plist"), support: support) { return }
        defaults.removeObject(forKey: markerKey)
        defaults.synchronize()
        CFPreferencesSetAppValue(markerKey as CFString, nil, app)
        CFPreferencesAppSynchronize(app)
        fatalError("Les tests utiliseraient les vrais réglages ou le vrai journal de l'app : arrêt")
    }

    /// Le fichier de réglages existe et, comme Application Support, se trouve
    /// sous `home`, liens symboliques résolus.
    static func areInside(_ home: URL, settingsFile: URL, support: URL) -> Bool {
        let root = home.resolvingSymlinksInPath().path + "/"
        return FileManager.default.fileExists(atPath: settingsFile.path)
            && [settingsFile, support].allSatisfy { $0.resolvingSymlinksInPath().path.hasPrefix(root) }
    }

    /// Un dossier par processus : deux passages en parallèle ne se gênent pas,
    /// et chaque passage efface ceux qui sont terminés.
    private static func removeFinishedRuns(in parent: URL) {
        let runs = (try? FileManager.default.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)) ?? []
        for run in runs {
            guard let pid = pid_t(run.lastPathComponent), pid == getpid() || (kill(pid, 0) == -1 && errno == ESRCH) else { continue }
            try? FileManager.default.removeItem(at: run)
        }
    }

    // MARK: - Domaines remplacés par des chemins

    /// `nil` désigne les réglages de l'app, comme pour `UserDefaults(suiteName:)`.
    private static func path(for domain: NSString?) -> NSString? {
        guard let home else { return domain }
        let name = domain as String? ?? Bundle.main.bundleIdentifier ?? "HydroBar"
        guard !name.hasPrefix("/"), name != UserDefaults.globalDomain else { return domain }
        return home.appendingPathComponent(name).path as NSString
    }

    // Pointeurs bruts : `init` rend l'objet qu'il reçoit, ARC n'a rien à compter ici.
    private typealias Object = UnsafeMutableRawPointer

    private static func redirectDefaults() {
        let standardBlock: @convention(block) (AnyObject) -> UserDefaults? = { _ in standard }
        replace(class_getClassMethod(UserDefaults.self, #selector(getter: UserDefaults.standard))) { _ in standardBlock }

        replace(class_getInstanceMethod(UserDefaults.self, #selector(UserDefaults.init(suiteName:)))) { original in
            let call = unsafeBitCast(original, to: (@convention(c) (Object, Selector, NSString?) -> Object?).self)
            let block: @convention(block) (Object, NSString?) -> Object? = {
                call($0, #selector(UserDefaults.init(suiteName:)), path(for: $1))
            }
            return block
        }
        replace(class_getInstanceMethod(UserDefaults.self, #selector(UserDefaults.persistentDomain(forName:)))) { original in
            let call = unsafeBitCast(original, to: (@convention(c) (UserDefaults, Selector, NSString?) -> NSDictionary?).self)
            let block: @convention(block) (UserDefaults, NSString?) -> NSDictionary? = {
                call($0, #selector(UserDefaults.persistentDomain(forName:)), path(for: $1))
            }
            return block
        }
        replace(class_getInstanceMethod(UserDefaults.self, #selector(UserDefaults.removePersistentDomain(forName:)))) { original in
            let call = unsafeBitCast(original, to: (@convention(c) (UserDefaults, Selector, NSString?) -> Void).self)
            let block: @convention(block) (UserDefaults, NSString?) -> Void = {
                call($0, #selector(UserDefaults.removePersistentDomain(forName:)), path(for: $1))
            }
            return block
        }
        replace(class_getInstanceMethod(UserDefaults.self, #selector(UserDefaults.setPersistentDomain(_:forName:)))) { original in
            let call = unsafeBitCast(original, to: (@convention(c) (UserDefaults, Selector, NSDictionary, NSString?) -> Void).self)
            let block: @convention(block) (UserDefaults, NSDictionary, NSString?) -> Void = {
                call($0, #selector(UserDefaults.setPersistentDomain(_:forName:)), $1, path(for: $2))
            }
            return block
        }
    }

    private static func replace(_ method: Method?, with block: (IMP) -> Any) {
        guard let method else { fatalError("UserDefaults a changé : les tests ne sont plus isolés") }
        method_setImplementation(method, imp_implementationWithBlock(block(method_getImplementation(method))))
    }
}
#endif
