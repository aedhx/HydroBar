# Corrections de l'audit de décembre 2026 : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** corriger les défauts confirmés par le contre-audit du commit 9410256 : ne jamais publier l'app gratuite sans date de fin de l'ère payante, ne jamais perdre ni compter deux fois une prise, dire la vérité sur l'état de la synchro, et réparer les gestes de l'app qui trompent (maintien, annulation, intents, gourde, bilan, Concentration).

**Architecture:** les règles vont dans HydroBarCore, en fonctions pures testées (`JournalRecovery`, `DayKey`, `DayMath`, `ProgressPercent`, ajouts à `IntakeLog`, `HoldToAdd`, `Bottle`, `HydrationStats`). La synchro garde `SyncCoordinator` ; ses échecs d'envoi et ses changements locaux passent dans deux fichiers à part. Les effets restent dans `HydrationManager`, dans ses fichiers d'extension. Les données (Tasks 2 à 5) passent avant les rappels et l'interface (Tasks 6 à 10) ; la recette (Task 11) puis le découpage du manager (Task 12) ferment le lot.

**Tech Stack:** SwiftUI (iOS 18, macOS 15.1), Swift Testing hébergé dans l'app Mac (`@testable import HydroBar`), CKSyncEngine, WidgetKit, App Intents, UserNotifications, String Catalogs.

**Spec:** les rapports du contre-audit `contexte.md`, `contre-logique.md`, `contre-app.md` et la section D de `contre-features.md` (dossier `audit56/` du scratchpad de la session), plus le périmètre validé par Antoine. Chaque constat retenu a été relu dans le code ; ce plan se suffit à lui-même.

## Écarts et précisions par rapport à l'audit

1. **Deux constats ajoutés pendant l'écriture du plan.**
   - *Santé* : `HealthReconciler.diff` supprime tout échantillon inscrit au registre dont la prise n'est plus dans le journal. Un journal perdu ou vide efface donc de Santé l'eau écrite par HydroBar. La Task 2 ne supprime plus que ce qui a une pierre tombale.
   - *Taille des lots* : `CloudSyncEngine.batchSize = 300`. L'en-tête `CKSyncEngine.h` du SDK Xcode 27.0 annonce 250 fiches au plus par lot, sinon `limitExceeded` ; `CKError.h` parle encore de 400. Rien n'a été essayé contre le vrai iCloud. La Task 4 descend à 200 et traite `limitExceeded` en réduisant le lot.
2. **UUID déterministe des totaux v1** : il porte le jour **et** la quantité. Avec le jour seul, deux Mac aux totaux différents auraient eu la même fiche avec deux contenus, sans jamais converger (`mergeIntake` garde le corps local).
3. **Une copie du même total v1 ne compte qu'une fois ; deux totaux différents restent.** Règle changée après la relecture de la Task 3. La première version gardait le plus grand total du jour. Or la v1 datait chaque journée de minuit sur place et la v2.0.2 l'a rangée dans le fuseau du moment : un aller-retour New York, Paris, New York sur un seul Mac laisse deux vraies journées sous le même midi, et la réparation en supprimait une, sans rien dire et jusque dans iCloud. Un double visible vaut mieux qu'une journée effacée. Voir l'encadré de la Task 3.
4. **`paidEraEnd`** : le plan ne choisit pas la date ; il empêche seulement une archive de l'oublier. L'archive iPhone se fait à la main dans Xcode : la garde y est une étape de la documentation, pas un blocage.
5. **Libellé « behind your pace »** : la clé morte du catalogue est « You're behind your pace for today. Time for a glass! ». C'est elle qui est retirée.
6. **« Empêche l'App Nap »** (minuteur de Concentration) est exagéré : un minuteur avec tolérance ne l'interdit pas. Le minuteur inutile est quand même supprimé (Task 10).
7. **Typographie** : l'audit compte 44 espaces dans 28 valeurs françaises. Le motif de la Task 10, essayé sur les quatre catalogues, trouve 49 clés, toutes dans `HydroBarShared` (guillemets compris).
8. **Aucun constat du périmètre validé n'a été trouvé faux.**
9. **Base du plan** : code du commit 9410256. Le commit 3b7f049, arrivé depuis, n'ajoute que la spec des cartes de partage et de l'écran « Essentiel », hors périmètre. Si cet écran est construit avant ce plan, les retouches de `TodayView.swift` (Task 2) sont à reposer.

## Constats mineurs reportés, avec la raison

| Constat | Raison du report |
|---|---|
| ⌘Z dans un champ, ⌘, qui ouvre une fenêtre vide | À reproduire d'abord sur un Mac ; la chaîne de menus est partagée avec l'annulation des boissons |
| Raccourcis globaux non réenregistrés quand le nombre de touches change | Demande une décision : que devient le raccourci d'une touche retirée ? |
| Les choix de l'accueil iPhone l'emportent sur ceux du Mac | L'accueil est hors périmètre |
| Purge des sauvegardes d'avant synchro | Durée de garde à décider |
| Ancien jalon fêté à la première synchro | La règle est confirmée, l'affichage ne l'est pas |
| Texte anglais de l'autorisation Concentration (Mac hors App Store) | Ne touche pas les versions App Store |
| Ne jamais renvoyer une fiche au-dessus d'un schéma plus récent (moitié de N12) | Latent : à faire avec le prochain changement de format. L'autre moitié est une décision d'Antoine |

## Global Constraints

- Branche `aedhx/ios-integration`. Avant **chaque** commit : `test "$(git branch --show-current)" = "aedhx/ios-integration"`. Pas de push. Jamais de `git stash` nu : la pile est partagée entre worktrees.
- Ne jamais éditer `project.pbxproj` : les dossiers sont synchronisés, un fichier créé au bon endroit rejoint ses cibles. Le widget ne compile, hors de son dossier, que `AppGroupStore.swift`, `RingFill.swift`, `RingTheme.swift`, `WallpaperStyle.swift` (et HydroBarBrand sur iOS) : tout ce qu'il partage va dans `AppGroupStore.swift`.
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os.
- Toute nouvelle chaîne est traduite dans les 9 langues (en, de, es, fr, it, ja, nl, pt, zh-Hans) : clé en anglais, vouvoiement en français, U+202F avant `;` `:` `?` `!` `%`, apostrophe droite. Passer par `src/scripts/add-strings.py`.
- SwiftLint : fichier 600, type 400, ligne 160. `HydrationManager.swift` fait 1 369 lignes et l'erreur est à 1 400 : tout code neuf va dans un fichier d'extension.
- Ne jamais lancer l'app Mac Debug (elle partage les données de l'app installée). Simulateur « HydroBar Shots » uniquement.
- Ne jamais afficher `DEVELOPMENT_TEAM`. Ne pas committer `.superpowers/`, `build/`, `src/marketing/node_modules/`.
- Commits terminés par : `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`

Commandes, depuis la racine du worktree :

```bash
# TEST
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"
# TEST d'une seule suite : ajouter -only-testing:HydroBarTests/<Suite>
# IOS
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim CODE_SIGNING_ALLOWED=NO
# GARDES
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh
# LINT
/opt/homebrew/bin/swiftlint lint --quiet --config src/HydroBar/.swiftlint.yml
# COMPTE
xcrun xcresulttool get test-results summary --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'
```

« VERT » veut dire : TEST réussit, IOS compile, GARDES passent, LINT sans erreur. Avant la Task 1, lancer TEST puis COMPTE et noter le total (902 annoncés, non revérifiés ici). Un test existant qui contredit une correction est modifié dans la même tâche, et le message de commit le dit.

---

### Task 1: Une archive App Store ne peut plus oublier la fin de l'ère payante

Avec `paidEraEnd == nil`, `SupportPack` considère que l'app est encore payante : le pack serait offert à tous ceux qui installent la version gratuite, puis repris le jour où la date est posée.

**Files:**
- Create: `src/scripts/check-paid-era.sh`
- Modify: `src/scripts/build-appstore.sh` (juste après `cd "$(dirname "$0")/../.."`, et les variables de l'en-tête)
- Modify: `docs/PUBLICATION_MAC_APP_STORE.md` (§ 5 et « Passage au gratuit + pack Soutien »), `docs/TESTFLIGHT_IOS.md` (§ 4)

**Interfaces:**
- Produces: `check-paid-era.sh [fichier]`, code 0 si l'archive est permise, 1 sinon ; variable `APP_STILL_PAID=1`.

- [ ] **Step 1: Écrire l'essai, qui échoue (RED)**

```bash
mkdir -p build/paid-era
cp src/HydroBar/HydroBarCore/SupportPack.swift build/paid-era/nil.swift
sed -E 's/(static let paidEraEnd: Date\? *= *)nil/\1Date(timeIntervalSince1970: 1_800_000_000)/' build/paid-era/nil.swift > build/paid-era/date.swift
: > build/paid-era/vide.swift
G=src/scripts/check-paid-era.sh
bash $G build/paid-era/nil.swift;  echo "nil: $?"
APP_STILL_PAID=1 bash $G build/paid-era/nil.swift; echo "payante: $?"
bash $G build/paid-era/date.swift; echo "date: $?"
bash $G build/paid-era/vide.swift; echo "introuvable: $?"
```

Expected: `No such file or directory`, quatre codes 127.

- [ ] **Step 2: Écrire la garde**

```bash
#!/usr/bin/env bash
# Refuse une archive App Store tant que la fin de l'ère payante n'est pas
# datée (SupportPack.paidEraEnd). Sans date, le pack Soutien serait offert à
# tous les nouveaux utilisateurs de la version gratuite, puis repris.
#
# Usage : src/scripts/check-paid-era.sh [SupportPack.swift]
#   APP_STILL_PAID=1  l'app soumise est encore payante : la date peut manquer.
set -euo pipefail

file="${1:-src/HydroBar/HydroBarCore/SupportPack.swift}"

if ! grep -qE 'static let paidEraEnd: Date\?[[:space:]]*=' "$file"; then
  echo "✗ paidEraEnd introuvable dans $file : la garde est à mettre à jour." >&2
  exit 1
fi
if ! grep -qE 'static let paidEraEnd: Date\?[[:space:]]*=[[:space:]]*nil' "$file"; then
  echo "✓ paidEraEnd est renseignée."
  exit 0
fi
if [[ "${APP_STILL_PAID:-0}" == "1" ]]; then
  echo "⚠ paidEraEnd vaut nil : permis, l'app est déclarée encore payante."
  exit 0
fi
cat >&2 <<'MSG'
✗ SupportPack.paidEraEnd vaut nil.
  Version gratuite : renseignez la date du passage au gratuit.
  App encore payante : relancez avec APP_STILL_PAID=1.
MSG
exit 1
```

Dans `build-appstore.sh`, ajouter à la liste des variables de l'en-tête `#   APP_STILL_PAID=1  l'app soumise est encore payante (voir check-paid-era.sh)`, puis après le `cd` :

```bash
bash src/scripts/check-paid-era.sh
```

- [ ] **Step 3: Relancer l'essai (GREEN)**

Expected: `nil: 1`, `payante: 0`, `date: 0`, `introuvable: 1`. Vérifier aussi que `bash src/scripts/build-appstore.sh` s'arrête sur ce message, code 1, **avant** toute archive (ne pas lancer avec `APP_STILL_PAID=1` : le script archiverait).

- [ ] **Step 4: Documentation**

`docs/PUBLICATION_MAC_APP_STORE.md` § 5, sous le bloc de commande :

```markdown
Le script s'arrête si `SupportPack.paidEraEnd` vaut `nil`. Tant que l'app est payante, dites-le :
`APP_STILL_PAID=1 ./src/scripts/build-appstore.sh`. Pour la version gratuite, renseignez la date
(voir « Passage au gratuit + pack Soutien ») ; n'utilisez jamais `APP_STILL_PAID=1` pour elle.
```

Dans « Passage au gratuit + pack Soutien », compléter l'item sur `paidEraEnd` : « `build-appstore.sh` refuse l'archive sans cette date ; l'archive iPhone, faite dans Xcode, n'est pas bloquée : lancer `bash src/scripts/check-paid-era.sh` juste avant. » Même phrase dans `docs/TESTFLIGHT_IOS.md` § 4, avant l'archive.

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/scripts/check-paid-era.sh src/scripts/build-appstore.sh docs/PUBLICATION_MAC_APP_STORE.md docs/TESTFLIGHT_IOS.md && git commit -m "Archive App Store refusée sans date de fin de l'ère payante

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 2: Journal illisible, abîmé ou perdu

Aujourd'hui une lecture refusée (fichier protégé, disque) est traitée comme une corruption : le fichier est mis de côté et un journal vide est **écrit**. Une prise mal formée écarte tout le journal. Et comme le moteur garde son état, iCloud ne renvoie jamais ce qui a été perdu ici.

**Sans perte :** une lecture refusée n'écrit et ne renomme rien. Un fichier abîmé est renommé ; un fichier lu en partie est copié avant d'être réécrit ; si la copie échoue, on ne touche à rien. **Idempotent :** après réécriture le fichier est sain, donc la copie ne se refait pas ; le repère de perte reste posé jusqu'à ce que l'état de synchro soit vidé, et vider deux fois revient au même.

**Files:**
- Create: `HydroBarCore/IntakeLogTypes.swift`, `HydroBarCore/JournalRecovery.swift`, `HydroBarShared/HydrationManager+Journal.swift`
- Modify: `HydroBarCore/IntakeLog.swift`, `IntakeLogStore.swift`, `HydrationStore.swift`, `HealthReconciler.swift`, `HealthWriteEngine.swift`
- Modify: `HydroBarSync/SyncCoordinator.swift`, `SyncStateStore.swift` ; `HydroBarShared/HydrationManager.swift`, `+Notifications.swift`, `+Sync.swift` ; `HydroBariOS/HealthWriter.swift`
- Modify: `HydroBarUI/ReadOnlyNotice.swift` et ses quatre appels (`HydroBar/MainView.swift`, `HydroBariOS/TodayView.swift`, `HydroBariOS/DayDetailSheet.swift`, `HydroBarUI/DayDetailView.swift`)
- Test: `HydroBarTests/JournalRecoveryTests.swift` (nouveau), `IntakeLogTests.swift`, `HealthReconcilerTests.swift`, `HealthWriteEngineTests.swift`, `SyncTestDoubles.swift`

**Interfaces:**
- Produces: `IntakeLogStore.LoadResult` = `missing | loaded(IntakeLog) | loadedPartially(IntakeLog, skipped: Int, copyName: String) | corrupt(backupName: String) | newerVersion(IntakeLog) | unreadable`
- Produces: `IntakeLogStore.keepCopy(named: String) -> Bool`, `LossyIntakeReport`, `CodingUserInfoKey.lossyIntakes`
- Produces: `JournalRecovery.firstSyncKey`, `.lossKey`, `.noteLoss(in:)`, `.hasSynced(in:) -> Bool`
- Produces: `HydrationStore.isUnavailable`, `.markUnavailable()` ; `SyncHost.isJournalAvailable`, `.journalBecameAvailable: AnyPublisher<Void, Never>` ; `SyncStateStore.journalWasLost: Bool`
- Produces: `HealthReconciler.diff(wanted:written:deleted: Set<String>)`, `HealthWriteEngine.reconcile(deleted:wanted:)`
- Produces: `HydrationManager.reloadJournalIfUnavailable() -> Bool`

- [ ] **Step 1: Déplacer les petits types**

Couper de `IntakeLog.swift` vers `IntakeLogTypes.swift` (`import Foundation`), sans rien changer : `DayGoal`, `MergeOutcome`, `IntakeMergeResult`. `IntakeLog.swift` passe de 514 à environ 460 lignes ; les Tasks 3 et 5 y ajoutent du code qui doit rester là (`private(set)`). VERT attendu.

- [ ] **Step 2: Tests rouges du fichier**

```swift
//
//  JournalRecoveryTests.swift
//  HydroBarTests
//
//  Journal illisible, abîmé ou perdu : rien n'est écrasé, et iCloud rend ce
//  qu'il connaît.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct JournalRecoveryTests {
    private func makeStore() throws -> IntakeLogStore {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HydroBarTests.journal.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return IntakeLogStore(directory: directory)
    }

    private func files(_ store: IntakeLogStore) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: store.directory.path).sorted()
    }

    private let good = #"{"id":"6F9619FF-8B86-4011-B42D-00C04FC964FF","date":"2026-09-15T09:00:00Z","amountMl":250}"#

    @Test func aRefusedReadIsNotACorruption() throws {
        let store = try makeStore()
        try store.save(IntakeLog(events: [IntakeEvent(date: Date(timeIntervalSince1970: 1_790_000_000), amountMl: 250)]))
        let path = store.fileURL.path
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: path) }

        #expect(store.load() == .unreadable)
        #expect(try files(store) == [IntakeLogStore.fileName])

        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: path)
        guard case .loaded(let log) = store.load() else {
            Issue.record("Le journal doit se relire une fois l'accès revenu")
            return
        }
        #expect(log.events.count == 1)
    }

    @Test func oneMalformedIntakeKeepsTheOthers() throws {
        let store = try makeStore()
        let json = #"{"version":3,"events":[\#(good),{"id":"pas-un-uuid","amountMl":100}]}"#
        try Data(json.utf8).write(to: store.fileURL)

        guard case .loadedPartially(let log, let skipped, let copyName) = store.load() else {
            Issue.record("Une prise mal formée ne doit pas écarter le journal")
            return
        }
        #expect(log.events.map(\.amountMl) == [250])
        #expect(skipped == 1)
        let copy = try Data(contentsOf: store.directory.appendingPathComponent(copyName))
        #expect(copy == Data(json.utf8))

        // Réécrit une fois, il est sain : aucune autre copie.
        try store.save(log)
        #expect(store.load() == .loaded(log))
        #expect(try files(store).count == 2)
    }

    /// L'import reste strict : un fichier choisi à la main se refuse en bloc.
    @Test func aPlainDecodeStaysStrict() {
        let json = #"{"version":3,"events":[{"id":"pas-un-uuid","amountMl":100}]}"#
        #expect(throws: (any Error).self) {
            try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(json.utf8))
        }
    }

    @Test func anUnavailableJournalRefusesEveryWrite() throws {
        let store = HydrationStore(log: IntakeLog())
        store.markUnavailable()
        #expect(store.isReadOnly)
        #expect(store.add(amountMl: 250, goalMl: 2000) == nil)
        #expect(!store.applyRemote(IntakeLog(events: [IntakeEvent(date: Date(), amountMl: 1)])))
        store.replaceLog(IntakeLog(), persist: false)
        #expect(!store.isUnavailable)
        #expect(store.add(amountMl: 250, goalMl: 2000) != nil)
    }

    @MainActor @Test func aLostJournalIsFetchedAgainFromICloud() async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.store.engineState = Data("ancien".utf8)
        h.store.setSystemFields(Data([1]), forRecordName: "connue")
        h.store.journalWasLost = true

        await h.coordinator.start()
        #expect(h.driver.startedWithState == nil)
        #expect(h.store.systemFields(forRecordName: "connue") == nil)
        #expect(!h.store.journalWasLost)
        #expect(h.store.firstSyncDone)
    }

    @MainActor @Test func syncWaitsForAReadableJournal() async {
        let h = SyncHarness()
        h.host.isJournalAvailable = false
        await h.coordinator.start()
        #expect(h.driver.startCount == 0)
        #expect(h.host.backups == 0)

        h.host.isJournalAvailable = true
        h.host.availability.send()
        await settleSync { h.driver.startCount == 1 }
        #expect(h.driver.startCount == 1)
    }

    @Test func healthOnlyDeletesWhatWasDeletedHere() {
        let gone = UUID().uuidString
        let deleted = UUID().uuidString
        let diff = HealthReconciler.diff(wanted: [], written: [gone: 1, deleted: 1], deleted: [deleted])
        #expect(diff.toDelete.map(\.uuidString) == [deleted])
    }
}
```

Dans `SyncTestDoubles.swift` : `SyncFakeDriver` reçoit `private(set) var startedWithState: Data?`, posé dans `start(stateData:)` ; `SyncFakeHost` reçoit `var isJournalAvailable = true`, `let availability = PassthroughSubject<Void, Never>()` et `var journalBecameAvailable: AnyPublisher<Void, Never> { availability.eraseToAnyPublisher() }`.

Run: TEST `-only-testing:HydroBarTests/JournalRecoveryTests`. Expected: échec de compilation (`type 'IntakeLogStore.LoadResult' has no member 'unreadable'`).

- [ ] **Step 3: Lecture prise par prise**

`IntakeLogTypes.swift` :

```swift
extension CodingUserInfoKey {
    /// Présent : une prise mal formée est comptée et sautée au lieu de faire
    /// échouer tout le journal. Réservé au fichier de l'app ; un import reste strict.
    static let lossyIntakes = CodingUserInfoKey(rawValue: "hydrobar.lossyIntakes")!
}

/// Compte les prises sautées pendant une lecture.
final class LossyIntakeReport {
    var skipped = 0
}
```

(Si `force_unwrapping` est actif dans le lint, garder la ligne avec un `swiftlint:disable:next` justifié.) Dans `IntakeLog`, à côté de `LossyDrink` :

```swift
    private struct LossyEvent: Decodable {
        let event: IntakeEvent?
        init(from decoder: Decoder) throws { event = try? IntakeEvent(from: decoder) }
    }

    private static func decodeEvents(_ container: KeyedDecodingContainer<CodingKeys>, report: LossyIntakeReport?) throws -> [IntakeEvent] {
        guard let report else { return try container.decode([IntakeEvent].self, forKey: .events) }
        let items = try container.decode([LossyEvent].self, forKey: .events)
        let events = items.compactMap(\.event)
        report.skipped = items.count - events.count
        return events
    }
```

et dans `init(from:)` :

```swift
        let report = decoder.userInfo[.lossyIntakes] as? LossyIntakeReport
        events = try Self.decodeEvents(container, report: report).sorted { $0.date < $1.date }
```

- [ ] **Step 4: `IntakeLogStore`**

Le cas `corrupt` porte désormais un nom non optionnel ; adapter `setsACorruptLogAsideInsteadOfOverwritingIt` (retirer le `try #require`). Remplacer la lecture et le bloc `do/catch` de `load()` :

```swift
        // Le fichier est là mais ne se lit pas : iPhone pas encore déverrouillé
        // depuis son démarrage, droits, disque. Ce n'est pas une corruption :
        // on n'y touche pas, on réessaiera.
        guard let data = try? Data(contentsOf: fileURL) else { return .unreadable }
```

```swift
        let report = LossyIntakeReport()
        let decoder = Self.decoder
        decoder.userInfo[.lossyIntakes] = report
        guard let log = try? decoder.decode(IntakeLog.self, from: data) else {
            // Mise de côté impossible : ne rien écrire par-dessus.
            guard let name = quarantine(fileURL) else { return .unreadable }
            return .corrupt(backupName: name)
        }
        if log.version < IntakeLog.currentVersion {
            keepPreviousVersion(data)
        } else {
            diskVersion.markCurrent()
        }
        guard report.skipped > 0 else { return .loaded(log) }
        let copyName = "intakeLog.partial-\(Int(Date().timeIntervalSince1970)).json"
        guard keepCopy(named: copyName) else { return .unreadable }
        return .loadedPartially(log, skipped: report.skipped, copyName: copyName)
```

```swift
    /// Copie le fichier actuel sous `name`, une seule fois. À appeler avant une
    /// réparation : `false` si la copie n'existe pas à la sortie, et la
    /// réparation attend alors.
    @discardableResult
    func keepCopy(named name: String) -> Bool {
        let copy = directory.appendingPathComponent(name)
        if fileManager.fileExists(atPath: copy.path) { return true }
        guard fileManager.fileExists(atPath: fileURL.path) else { return true }
        return (try? fileManager.copyItem(at: fileURL, to: copy)) != nil
    }
```

- [ ] **Step 5: `HydrationStore` et `JournalRecovery`**

```swift
    /// Le fichier existe mais ne se lit pas pour l'instant : le journal en
    /// mémoire est vide sans l'être vraiment. Rien ne s'écrit.
    private(set) var isUnavailable = false

    var isReadOnly: Bool { isUnavailable || log.isFromNewerVersion }

    func markUnavailable() {
        log = IntakeLog()
        undoStack.removeAll()
        isUnavailable = true
    }
```

`replaceLog(_:persist:)` commence par `isUnavailable = false`. Puis `JournalRecovery.swift` :

```swift
//
//  JournalRecovery.swift
//  HydroBarCore
//
//  Journal perdu, en tout ou partie, sur un appareil déjà synchronisé : un
//  repère demande à la synchro de tout relire. Sans lui, le moteur croit que
//  cet appareil a déjà tout reçu.
//

import Foundation

enum JournalRecovery {
    static let firstSyncKey = "syncFirstSyncDone"
    static let lossKey = "syncJournalWasLost"

    /// Cet appareil a déjà échangé avec iCloud : son historique v1 y est, le
    /// re-migrer ferait revenir des jours supprimés.
    static func hasSynced(in defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: firstSyncKey) || defaults.bool(forKey: lossKey)
    }

    /// Sans effet sur un appareil jamais synchronisé.
    static func noteLoss(in defaults: UserDefaults) {
        guard hasSynced(in: defaults) else { return }
        defaults.set(true, forKey: lossKey)
    }
}
```

`SyncStateStore.Key.firstSyncDone` devient `JournalRecovery.firstSyncKey` (même valeur) et le magasin gagne :

```swift
    /// Le journal local a été perdu depuis la dernière synchro.
    var journalWasLost: Bool {
        get { defaults.bool(forKey: JournalRecovery.lossKey) }
        set { defaults.set(newValue, forKey: JournalRecovery.lossKey) }
    }
```

- [ ] **Step 6: Coordinateur**

`SyncHost` gagne `var isJournalAvailable: Bool { get }` et `var journalBecameAvailable: AnyPublisher<Void, Never> { get }`. En tête de `run(_:)` :

```swift
        guard host.isJournalAvailable else { return setState(.error) }
        guard !host.syncLog.isFromNewerVersion else { return setState(.newerVersionElsewhere) }
        if store.journalWasLost {
            // Tout relire : l'état du moteur dit que cet appareil a déjà tout.
            // Rien ne se perd, les fiches inconnues repartent après la récupération.
            store.clear()
            store.journalWasLost = false
        }
```

et dans `subscribeToLocalChanges()` :

```swift
        host.journalBecameAvailable
            .sink { [weak self] in Self.onMain { self?.activate() } }
            .store(in: &cancellables)
```

- [ ] **Step 7: Santé**

`HealthReconciler.diff` : ajouter le paramètre et filtrer.

```swift
    /// `deleted` : UUID portant une pierre tombale. Une prise simplement
    /// absente (journal perdu, pas encore rendu par iCloud) reste dans Santé.
    static func diff(wanted: [Sample], written: [String: Int], deleted: Set<String>) -> Diff {
```

```swift
        let toDelete = written.keys.filter { !wantedIDs.contains($0) && deleted.contains($0) }
            .sorted().compactMap(UUID.init(uuidString:))
```

`HealthWriteEngine.reconcile(deleted: @escaping @MainActor () -> Set<String>, wanted: …)` passe `deleted()` à `pass`, relu à chaque passage comme `wanted`. `HealthWriter.reconcile()` :

```swift
        guard HealthAccess.isAvailable, HydrationManager.shared.isJournalAvailable else { return }
        await engine.reconcile(deleted: { Set(HydrationManager.shared.log.deletedIDs.keys) }, wanted: { activation, registered in
            HealthReconciler.wanted(from: HydrationManager.shared.log, since: activation, registered: registered)
        })
```

Mettre à jour les appels des tests existants : `deleted: [removed.uuidString]` là où une suppression est attendue, `[]` ailleurs. Dans `HealthWriteEngineTests`, passer `deleted: { … }` avec les identifiants dont le test attend la suppression.

- [ ] **Step 8: Manager**

Créer `HydrationManager+Journal.swift` et y déplacer `loadLog()` et `migratedLegacyLog()`. Retirer `private` de `storedCurrentMl`, `lastResetDateString`, `updateLastResetDate()` et `report(issue:)`. Ajouter à la classe `let journalAvailability = PassthroughSubject<Void, Never>()`.

```swift
import Combine
import Foundation
#if os(iOS)
import UIKit
#endif

extension HydrationManager {
    var isJournalAvailable: Bool { !journal.isUnavailable }
    var journalBecameAvailable: AnyPublisher<Void, Never> { journalAvailability.eraseToAnyPublisher() }

    func loadLog() {
        switch logFile.load() {
        case .loaded(let loaded):
            journal.replaceLog(loaded, persist: false)
        case .loadedPartially(let loaded, let skipped, let copyName):
            Self.logger.error("Journal : \(skipped, privacy: .public) prise(s) illisible(s), original gardé")
            report(issue: String(format: String(localized: "Some entries in %1$@ could not be read and were left out. The original file was kept as %2$@.",
                                                comment: "Data issue: part of the log was unreadable; both are file names"),
                                 IntakeLogStore.fileName, copyName))
            // Le repère avant l'écriture : un arrêt entre les deux ne l'oublie pas.
            JournalRecovery.noteLoss(in: .standard)
            journal.replaceLog(loaded, persist: true)
        case .missing:
            rebuildLog()
            // Le total en cours est désormais dans le journal. Laissé en place, il
            // serait repris une seconde fois par une migration de secours.
            storedCurrentMl = 0
        case .newerVersion(let newer):
            Self.logger.error("Journal d'une version plus récente (v\(newer.version, privacy: .public)) : lecture seule")
            journal.replaceLog(newer, persist: false)
        case .corrupt(let backupName):
            Self.logger.error("Journal illisible, mis de côté sous \(backupName, privacy: .public)")
            report(issue: String(format: String(localized: "%@ was unreadable and has been set aside as %@.",
                                                comment: "Data issue: corrupt file quarantined; %@ are file names"),
                                 IntakeLogStore.fileName, backupName))
            rebuildLog()
        case .unreadable:
            Self.logger.error("Journal présent mais lecture refusée : nouvel essai plus tard")
            journal.markUnavailable()
        }
        publishJournal()
    }

    /// Plus de journal : iCloud le rend si cet appareil a déjà synchronisé,
    /// sinon l'ancien historique v1, s'il existe, vaut mieux que rien.
    private func rebuildLog() {
        let synced = JournalRecovery.hasSynced(in: .standard)
        JournalRecovery.noteLoss(in: .standard)
        journal.replaceLog(synced ? IntakeLog() : migratedLegacyLog(), persist: true)
    }

    /// Minuteur, retour au premier plan, déverrouillage de l'iPhone.
    @discardableResult
    func reloadJournalIfUnavailable() -> Bool {
        guard journal.isUnavailable else { return false }
        loadLog()
        guard !journal.isUnavailable else { return false }
        updateLastResetDate()
        // La synchro d'abord : elle doit voir passer les prises du widget.
        journalAvailability.send()
        applyPendingWidgetDrinks()
        scheduleNotifications()
        syncToAppGroup()
        return true
    }

    #if os(iOS)
    func observeProtectedData() {
        NotificationCenter.default.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.reloadJournalIfUnavailable()
        }
    }
    #endif
}
```

Tant que le journal est indisponible, ne rien publier de faux :
- `init` : `if isJournalAvailable { updateLastResetDate() }` ;
- `flushPendingWrites()` : `guard isJournalAvailable else { return }` avant `writeWidgetSnapshot()` ;
- `scheduleNotifications()` : `guard isJournalAvailable else { return }` avant `removePendingReminders()` (les rappels déjà programmés restent) ;
- `catchUp()` et la fermeture du minuteur commencent par `reloadJournalIfUnavailable()` ;
- `setupTimers()` appelle `observeProtectedData()` sur iOS.

`isJournalAvailable` et `journalBecameAvailable` satisfont `SyncHost`. La clé « %@ is unreadable. » n'a plus d'appel : la retirer du catalogue.

- [ ] **Step 9: Notice et chaînes**

`ReadOnlyNotice` gagne `var isUnavailable = false` : quand il est vrai, icône `exclamationmark.triangle` et second texte. Les quatre appels passent `isUnavailable: !manager.isJournalAvailable`.

```bash
mkdir -p build/strings && cat > build/strings/t2.json <<'JSON'
[
 {"key":"Some entries in %1$@ could not be read and were left out. The original file was kept as %2$@.","comment":"Data issue: part of the log was unreadable; both are file names",
  "de":"Einige Einträge in %1$@ waren nicht lesbar und wurden ausgelassen. Die Originaldatei wurde als %2$@ aufbewahrt.",
  "es":"Algunos registros de %1$@ no se pudieron leer y se omitieron. El archivo original se guardó como %2$@.",
  "fr":"Certaines prises de %1$@ étaient illisibles et ont été laissées de côté. Le fichier d'origine a été gardé sous le nom %2$@.",
  "it":"Alcune voci di %1$@ non erano leggibili e sono state escluse. Il file originale è stato conservato come %2$@.",
  "ja":"%1$@ の一部の記録を読み取れなかったため、除外しました。元のファイルは %2$@ として保存されています。",
  "nl":"Sommige items in %1$@ waren onleesbaar en zijn weggelaten. Het originele bestand is bewaard als %2$@.",
  "pt":"Alguns registros de %1$@ não puderam ser lidos e foram omitidos. O arquivo original foi guardado como %2$@.",
  "zh-Hans":"%1$@ 中的部分记录无法读取，已被略过。原始文件已保存为 %2$@。"},
 {"key":"HydroBar can't read your log right now. Logging will resume as soon as it can.","comment":"Notice when the log file exists but cannot be read for now",
  "de":"HydroBar kann dein Protokoll gerade nicht lesen. Sobald es wieder geht, kannst du weiter eintragen.",
  "es":"HydroBar no puede leer tu registro en este momento. Podrás seguir anotando en cuanto sea posible.",
  "fr":"HydroBar ne peut pas lire votre journal pour le moment. Vous pourrez de nouveau noter vos boissons dès qu'il sera lisible.",
  "it":"HydroBar non riesce a leggere il tuo diario in questo momento. Potrai riprendere a registrare appena sarà leggibile.",
  "ja":"現在、記録を読み取れません。読み取れるようになり次第、記録を再開できます。",
  "nl":"HydroBar kan je logboek nu niet lezen. Zodra dat weer lukt, kun je verder noteren.",
  "pt":"O HydroBar não consegue ler seu registro agora. Você poderá voltar a registrar assim que for possível.",
  "zh-Hans":"HydroBar 目前无法读取你的记录。恢复读取后即可继续记录。"}
]
JSON
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/t2.json
```

- [ ] **Step 10: GREEN et commit**

Run: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Journal illisible ou perdu : rien n'est écrasé, iCloud le rend, Santé n'est plus vidée

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 3: Un total v1 ne compte pas deux fois

La migration v1 donne à chaque total un UUID aléatoire. Importer l'ancien historique, ou fusionner deux Mac migrés depuis la même copie, compte donc chaque journée deux fois.

> **Règle changée après relecture (22 décembre 2026).** « Le plus grand total du jour gagne » effaçait de vraies journées : voyage aller-retour vers l'est sur un seul Mac, copie migrée dans un autre fuseau, deux Mac aux historiques séparés. La règle livrée ne retire un total v1 que si une copie en reste :
>
> - même quantité, arrondie au millilitre ;
> - moins de douze heures d'écart ;
> - au moins un des deux porte un UUID aléatoire (migré avant cette version). Deux identifiants déterministes ne se remplacent jamais.
>
> Chaque total est comparé à tous ceux qui sont gardés, pas seulement au dernier. Reste l'identifiant déterministe, sinon le plus petit UUID ; jamais la quantité, dont une fraction de millilitre suffirait à ce que deux appareils effacent chacun la copie de l'autre. Dans un même fichier v1, deux entrées d'un même jour restent si elles diffèrent. Une entrée v1 garde aussi son jour d'origine quand elle est relue dans un autre fuseau.
>
> **Limites :** deux vraies journées égales au millilitre et rangées sous le même midi passent encore pour une copie ; une copie décalée ou différente reste comptée en double, visible, à supprimer à la main.
>
> Les blocs de code des Steps 1 à 4 montrent la première version. Le code et `LegacyAggregateTests.swift` font foi.

**Sans copie, rien n'est retiré :** le journal est copié (`intakeLog.before-dedup.json`) avant tout retrait, au lancement, à l'import et à la réception. Si la copie échoue, la fusion a lieu quand même, le double reste visible et aucune pierre tombale ne part ; un lancement ou une fusion ultérieurs réessaient. Les vraies prises ne sont jamais touchées. **Idempotent et convergent :** le choix ne dépend que de l'identifiant, la pierre tombale est datée du total lui-même : deux appareils posent la même, et un second passage ne trouve plus rien.

**Files:**
- Modify: `HydroBarCore/IntakeLog.swift`, `HydroBarCore/SyncMerge.swift`, `HydroBarCore/HydrationStore.swift`, `HydroBarShared/HydrationManager+Journal.swift`
- Modify: `HydroBar/AppDelegate+Sync.swift`, `HydroBariOS/AppDelegate.swift`
- Test: `HydroBarTests/LegacyAggregateTests.swift` (nouveau)

**Interfaces:**
- Consumes: `IntakeLogStore.keepCopy(named:)` (Task 2)
- Produces: `IntakeLog.legacyAggregateID(dayKey: String, amountMl: Double) -> UUID`, `mutating IntakeLog.collapseLegacyAggregates() -> [IntakeEvent]` (les perdants), `HydrationStore.collapseLegacyDuplicates(keepingCopy: () -> Bool) -> Int`, `HydrationManager.repairDoubledLegacyHistory()` ; ajoutés après relecture : le paramètre `keepingCopy` (par défaut, rien n'est retiré) de `IntakeLog.merge` et de `SyncMerge.apply`, `keepCopyBeforeDedup()` sur `HydrationStore` et `SyncHost`

- [ ] **Step 1: Tests rouges**

```swift
//
//  LegacyAggregateTests.swift
//  HydroBarTests
//
//  L'historique v1 (un total par jour) ne se compte jamais deux fois.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

@Suite struct LegacyAggregateTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func total(_ day: Int, _ ml: Double, hour: Int = 12, id: UUID = UUID()) -> IntakeEvent {
        IntakeEvent(id: id, date: at(day, hour), amountMl: ml, isAggregate: true)
    }

    private func migrated(_ entries: [(Int, Double)]) -> IntakeLog {
        IntakeLog.migrating(history: entries.map { HistoryEntry(date: at($0.0), amountMl: $0.1, targetMl: 2000) },
                            pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: utc)
    }

    @Test func theSameHistoryMigratedTwiceGivesTheSameLog() {
        let first = migrated([(13, 1800), (14, 2200)])
        var second = migrated([(13, 1800), (14, 2200)])
        #expect(first.events.map(\.id) == second.events.map(\.id))
        #expect(second.merge(first) == 0)
        #expect(second == first)
    }

    @Test func twoEntriesForOneDayKeepTheLarger() {
        let log = migrated([(13, 900), (13, 1800)])
        #expect(log.events.map(\.amountMl) == [1800])
    }

    /// Les journaux déjà migrés portent des UUID aléatoires.
    @Test func twoOldMigrationsCollapseToTheLargerTotal() {
        var log = IntakeLog(events: [total(13, 1800)])
        #expect(log.merge(IntakeLog(events: [total(13, 1750), total(14, 2000)])) == 1)
        #expect(log.events.map(\.amountMl) == [1800, 2000])
    }

    @Test func realIntakesOfThatDayStay() {
        let glass = IntakeEvent(date: at(13, 9), amountMl: 250)
        var log = IntakeLog(events: [glass, total(13, 1800)])
        log.merge(IntakeLog(events: [total(13, 1800)]))
        #expect(log.events.count == 2)
        #expect(log.events.contains(glass))
    }

    /// Midi à Paris et midi à New York : six heures d'écart, le même jour v1.
    @Test func twoTimeZonesAreTheSameDayButTwoDaysAreNot() {
        var log = IntakeLog(events: [total(13, 1800, hour: 10), total(13, 1700, hour: 16), total(14, 2000, hour: 10)])
        #expect(log.collapseLegacyAggregates().map(\.amountMl) == [1700])
        #expect(log.collapseLegacyAggregates().isEmpty)
    }

    @Test func bothSidesConvergeWhateverTheOrder() {
        let mine = total(13, 1800)
        let theirs = total(13, 1800)
        var a = IntakeLog(events: [mine])
        var b = IntakeLog(events: [theirs])
        let (a0, b0) = (a, b)
        a.merge(b0)
        b.merge(a0)
        #expect(a == b)
        #expect(a.events.count == 1)
        #expect(a.merge(b) == 0)
        #expect(a == b)
    }

    /// Restauré puis perdant : la pierre tombale ne doit pas être plus ancienne.
    @Test func aRestoredLoserStaysDeletedAfterAMerge() {
        let loser = IntakeEvent(date: at(13, 12), amountMl: 100, isAggregate: true, restoredAt: at(20))
        var log = IntakeLog(events: [loser, total(13, 1800)])
        log.collapseLegacyAggregates()
        log.mergeIntake(id: loser.id, incoming: loser, deletedAt: nil)
        #expect(log.events.map(\.amountMl) == [1800])
    }

    @Test func aReceivedDuplicateIsSentBackAsDeleted() throws {
        let mine = total(13, 1800)
        let theirs = total(13, 1500)
        let record = try #require(SyncMapper.record(for: .intake(theirs.id), in: IntakeLog(events: [theirs]), setting: { _ in nil }))
        let outcome = SyncMerge.apply([record], to: IntakeLog(events: [mine]), settingKeys: [], localSetting: { _ in nil })
        #expect(outcome.log.events == [mine])
        #expect(outcome.addedEvents.isEmpty)
        #expect(outcome.staleRemote == [.intake(theirs.id)])
    }

    @Test func anAlreadyDoubledJournalIsRepairedOnceAndAnnounced() {
        let store = HydrationStore(log: IntakeLog(events: [total(13, 1800), total(13, 1500)]), calendar: utc, now: { self.at(20) })
        var changes: [HydrationStore.Change] = []
        let watching = store.changes.sink { changes.append($0) }
        #expect(store.collapseLegacyDuplicates(keepingCopy: { false }) == 0)
        #expect(store.log.events.count == 2)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 1)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 0)
        #expect(changes.count == 1)
        #expect(!store.canUndo)
        watching.cancel()
    }
}
```

Run: `-only-testing:HydroBarTests/LegacyAggregateTests`. Expected: échec de compilation (`has no member 'collapseLegacyAggregates'`).

- [ ] **Step 2: `IntakeLog`**

Remplacer `aggregateEvent` et la boucle de `migrating` :

```swift
        // Deux entrées pour un même jour : la plus grande.
        var totals: [String: (day: Date, ml: Double)] = [:]
        for entry in history {
            let day = calendar.startOfDay(for: entry.date)
            let key = dayKey(for: day, calendar: calendar)
            log.dailyGoals[key] = DayGoal(ml: entry.targetMl, setAt: DayGoal.unknownDate)
            // La valeur en cours fait foi sur l'entrée archivée du même jour.
            guard key != pendingKey, entry.amountMl > (totals[key]?.ml ?? 0) else { continue }
            totals[key] = (day, entry.amountMl)
        }
        for total in totals.values {
            log.add(aggregateEvent(on: total.day, amountMl: total.ml, calendar: calendar))
        }
```

```swift
    private static func aggregateEvent(on day: Date, amountMl: Double, calendar: Calendar) -> IntakeEvent {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
        return IntakeEvent(id: legacyAggregateID(dayKey: dayKey(for: day, calendar: calendar), amountMl: amountMl),
                           date: noon, amountMl: amountMl, isAggregate: true)
    }

    /// Le même total du même jour a partout le même identifiant : la fusion n'y
    /// voit qu'une prise. La quantité en fait partie, sinon deux appareils
    /// garderaient deux contenus sous une même fiche.
    static func legacyAggregateID(dayKey: String, amountMl: Double) -> UUID {
        let ml = Int(min(max(amountMl.rounded(), 0), 65_535))
        let day = dayKey.filter(\.isNumber)
        return UUID(uuidString: "48594452-4F42-8152-8000-" + String(format: "%04X", ml) + day) ?? UUID()
    }
```

Puis la règle, dans la section « Fusion » :

```swift
    /// Deux totaux v1 à moins de douze heures l'un de l'autre sont le même
    /// jour, migré deux fois (même midi, fuseaux différents compris). Un seul
    /// reste : le plus grand, puis le plus petit identifiant.
    /// - Returns: les totaux retirés.
    @discardableResult
    mutating func collapseLegacyAggregates() -> [IntakeEvent] {
        var kept: IntakeEvent?
        var losers: [IntakeEvent] = []
        for event in events where event.isAggregate {
            guard let current = kept, event.date.timeIntervalSince(current.date) < 12 * 3600 else {
                kept = event
                continue
            }
            let wins = event.amountMl != current.amountMl
                ? event.amountMl > current.amountMl
                : event.id.uuidString < current.id.uuidString
            losers.append(wins ? current : event)
            if wins { kept = event }
        }
        // Datée du total : tous les appareils posent la même pierre tombale.
        // `remove` la repousse à `restoredAt` si le total avait été restauré.
        for loser in losers { remove(id: loser.id, at: loser.date.wholeSeconds) }
        return losers
    }
```

`merge(_:)` compte ce qui est vraiment nouveau :

```swift
        let before = Set(events.map(\.id))
```
en tête, l'ancien compteur retiré, et à la fin :
```swift
        let replaced = collapseLegacyAggregates().filter { before.contains($0.id) }.count
        return max(events.filter { !before.contains($0.id) }.count - replaced, 0)
```

- [ ] **Step 3: `SyncMerge` et `HydrationStore`**

À la fin de `SyncMerge.apply`, avant `return outcome` :

```swift
        let duplicates = outcome.log.collapseLegacyAggregates()
        if !duplicates.isEmpty {
            outcome.logChanged = true
            let ids = Set(duplicates.map(\.id))
            outcome.addedEvents.removeAll { ids.contains($0.id) }
            // La pierre tombale part, y compris pour un total déjà dans iCloud.
            for event in duplicates { markStale(.intake(event.id), true, in: &outcome) }
        }
```

`HydrationStore` :

```swift
    /// Journal doublé par deux migrations v1 avant cette version. Ne s'annule
    /// pas : ce n'est pas une action de l'utilisateur.
    /// - Parameter keepingCopy: appelé seulement s'il y a quelque chose à
    ///   retirer ; `false` reporte la réparation.
    @discardableResult
    func collapseLegacyDuplicates(keepingCopy: () -> Bool) -> Int {
        guard !isReadOnly else { return 0 }
        var repaired = log
        let removed = repaired.collapseLegacyAggregates()
        guard !removed.isEmpty, keepingCopy() else { return 0 }
        log = repaired
        save()
        changes.send(.removed(removed, deletedAt: now().wholeSeconds))
        return removed.count
    }
```

(`Change.removed` ne sert qu'à désigner les fiches à envoyer ; la date envoyée est celle de la pierre tombale du journal.)

- [ ] **Step 4: Au lancement, synchro à l'écoute**

`HydrationManager+Journal.swift` :

```swift
    /// Après le démarrage de la synchro, qui doit voir partir les totaux retirés.
    func repairDoubledLegacyHistory() {
        let removed = journal.collapseLegacyDuplicates { logFile.keepCopy(named: "intakeLog.before-dedup.json") }
        guard removed > 0 else { return }
        Self.logger.notice("Historique v1 doublé : \(removed, privacy: .public) total(aux) retiré(s)")
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
```

L'appeler juste avant `applyPendingWidgetDrinks()` dans `startSync()` (Mac), dans `didFinishLaunching` (iPhone) et dans `reloadJournalIfUnavailable()`.

- [ ] **Step 5: GREEN et commit**

Run: VERT, dont `IntakeLogTests`, `DataPortabilityTests` et `HydrationStoreTests` sans changement.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Historique v1 : un seul total par jour, à l'import, à la fusion et dans les journaux déjà doublés

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 4: Une synchro qui dit la vérité

Six défauts : une fiche refusée pour de bon est abandonnée sous « À jour » ; les lots dépassent la limite annoncée ; « À jour » est daté après une récupération ratée ; un réglage modifié juste après une réception peut perdre (horloges décalées) ; « Non précisé » ne se synchronise pas ; une prise de widget d'hier est jugée sur l'objectif d'aujourd'hui.

**Sans perte :** une fiche refusée reste dans le journal local et dans une liste durable, renvoyée au démarrage suivant ou par « Synchroniser maintenant ».

**Files:**
- Create: `HydroBarSync/SyncSendFailures.swift`, `HydroBarSync/SyncCoordinator+LocalChanges.swift`
- Modify: `HydroBarSync/SyncCoordinator.swift`, `SyncEngineDriving.swift`, `SyncStateStore.swift`
- Modify: `HydroBarCore/SyncedSettings.swift`, `HydrationStore.swift`, `UsageReasonStore.swift` ; `HydroBarShared/HydrationManager.swift` (`applyPendingWidgetDrinks`)
- Test: `HydroBarTests/SyncHonestyTests.swift` (nouveau), `SyncTestDoubles.swift`, `UsageReasonTests.swift`, `PendingDrinkTests.swift`

**Interfaces:**
- Produces: `enum SyncSendFailure { case engineRetries, smallerBatch, refused ; static func of(_ code: CKError.Code) -> SyncSendFailure }`
- Produces: `SyncEngineEvent.zoneFetchFailed(CKError.Code)`, `SyncEngineDriving.reduceBatchSize() -> Bool`, `BatchSize { static let initial = 200, minimum = 25 ; static func halved(_ size: Int) -> Int? }`
- Produces: `SyncStateStore.refusedRecordNames: [String]`, `.addRefused(_:)`, `.removeRefused(_:)`
- Produces: `Date.after(_ previous: Date?) -> Date` ; `HydrationStore.addPending(_:goalMl:)` : `goalMl` est désormais l'objectif **du jour de la prise**

- [ ] **Step 1: Tests rouges**

```swift
//
//  SyncHonestyTests.swift
//  HydroBarTests
//
//  Ce que l'app affiche de la synchro est vrai, et rien de refusé ne se perd.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

@MainActor
@Suite struct SyncHonestyTests {
    private let t0 = syncTestEpoch

    private func started(with event: IntakeEvent) async -> (SyncHarness, CKRecord.ID) {
        let h = SyncHarness()
        h.host.syncLog = IntakeLog(events: [event])
        await h.coordinator.start()
        return (h, RecordCodec.recordID(for: .intake(event.id)))
    }

    private func refuse(_ h: SyncHarness, _ id: CKRecord.ID, _ code: CKError.Code) {
        h.driver.onEvent?(.sentRecords(saved: [], failed: [FailedRecordSave(recordID: id, code: code, serverRecord: nil)]))
        h.driver.onEvent?(.didSend)
    }

    @Test func aRefusedRecordIsKeptAndShown() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await started(with: event)
        refuse(h, id, .invalidArguments)
        #expect(h.coordinator.state == .error)
        #expect(h.store.refusedRecordNames == [id.recordName])

        // « Synchroniser maintenant » la renvoie ; enregistrée, elle quitte la liste.
        h.driver.stop()
        await h.coordinator.syncNow()
        #expect(h.driver.pending.contains(id))
        h.driver.onEvent?(.sentRecords(saved: [syncCKRecord(SyncMapper.record(for: .intake(event.id), in: h.host.syncLog, setting: { _ in nil })!)],
                                       failed: []))
        h.driver.onEvent?(.didSend)
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aNetworkFailureIsLeftToTheEngine() async {
        let (h, id) = await started(with: IntakeEvent(date: t0, amountMl: 250))
        refuse(h, id, .networkFailure)
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aTooLargeBatchIsCutThenRefusedAtTheFloor() async {
        let (h, id) = await started(with: IntakeEvent(date: t0, amountMl: 250))
        h.driver.stop()
        await h.coordinator.start()
        refuse(h, id, .limitExceeded)
        #expect(h.driver.batchReductions == 1)
        #expect(h.driver.pending.contains(id))
        #expect(h.store.refusedRecordNames.isEmpty)

        h.driver.canReduceBatch = false
        refuse(h, id, .limitExceeded)
        #expect(h.store.refusedRecordNames == [id.recordName])
    }

    @Test func batchesStayUnderTheDocumentedLimit() {
        #expect(BatchSize.initial <= 250)
        #expect(BatchSize.halved(200) == 100)
        #expect(BatchSize.halved(30) == 25)
        #expect(BatchSize.halved(25) == nil)
    }

    @Test func aFailedZoneFetchDoesNotDateUpToDate() async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        let last = t0.addingTimeInterval(-3600)
        h.store.lastSync = last
        h.driver.onFetch = {
            h.driver.onEvent?(.willFetch)
            h.driver.onEvent?(.zoneFetchFailed(.networkFailure))
            h.driver.onEvent?(.didFetch)
        }
        h.driver.onSend = { h.driver.onEvent?(.didSend) }
        await h.coordinator.start()
        #expect(h.store.lastSync == last)
        #expect(h.coordinator.state == .upToDate(lastSync: last))
    }

    @Test func aFailedFirstFetchDoesNotFinishTheFirstSync() async {
        let h = SyncHarness()
        h.driver.onFetch = { h.driver.onEvent?(.zoneFetchFailed(.serverRejectedRequest)) }
        await h.coordinator.start()
        #expect(!h.store.firstSyncDone)
        #expect(h.coordinator.state == .error)
    }

    /// Zone pas encore créée : rien à recevoir, la première synchro continue.
    @Test func aMissingZoneIsNotAFailure() async {
        let h = SyncHarness()
        h.driver.onFetch = { h.driver.onEvent?(.zoneFetchFailed(.zoneNotFound)) }
        await h.coordinator.start()
        #expect(h.store.firstSyncDone)
    }

    // MARK: Tampons

    @Test func aSettingChangedAfterAReceptionAlwaysWins() throws {
        let name = "HydroBarTests.stamps.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let clock = t0
        let settings = SettingsSyncStore(defaults: defaults, now: { clock })
        let key = "targetMl"
        // L'autre appareil avance d'une heure.
        let ahead = t0.addingTimeInterval(3600)
        #expect(settings.applyRemote(SyncMerge.SettingUpdate(key: key, json: "2500", modifiedAt: ahead)))
        defaults.set(1800.0, forKey: key)
        settings.noteLocalWrite(key)
        #expect(settings.stamp(forKey: key) == ahead.addingTimeInterval(1))
    }

    @Test func aGoalSetAfterAReceptionAlwaysWins() {
        let ahead = t0.addingTimeInterval(3600)
        let key = IntakeLog.dayKey(for: t0, calendar: .current)
        let store = HydrationStore(log: IntakeLog(dailyGoals: [key: DayGoal(ml: 2500, setAt: ahead)]), now: { self.t0 })
        store.setTodayGoal(1800)
        #expect(store.log.dayGoal(forKey: key) == DayGoal(ml: 1800, setAt: ahead.addingTimeInterval(1)))
    }
}
```

`SyncFakeDriver` : `private(set) var batchReductions = 0`, `var canReduceBatch = true`, `func reduceBatchSize() -> Bool { guard canReduceBatch else { return false }; batchReductions += 1; return true }`.

Dans `UsageReasonTests.notSpecifiedClearsTheReasonButStaysAsked` : `defaults.object(...) == nil` devient `defaults.string(forKey: UsageReasonStore.reasonKey) == ""`. Dans `PendingDrinkTests` :

```swift
    /// Une journée passée sans objectif reçoit le sien, daté de ce jour-là :
    /// un objectif réellement réglé ce jour sur un autre appareil gagnera.
    @Test func aGoalGivenToAPastDayIsDatedThatDay() throws {
        let (store, _) = makeStore(at: at(day: 16, 8))
        _ = try #require(store.addPending(PendingDrink(date: at(day: 15, 23), amountMl: 250), goalMl: 1500))
        #expect(store.log.dayGoal(forKey: "2026-09-15") == DayGoal(ml: 1500, setAt: at(day: 15, 0)))
    }
```

Run: `-only-testing:HydroBarTests/SyncHonestyTests -only-testing:HydroBarTests/PendingDrinkTests -only-testing:HydroBarTests/UsageReasonTests`. Expected: échec de compilation (`cannot find 'BatchSize' in scope`).

- [ ] **Step 2: Faire de la place dans le coordinateur**

`SyncCoordinator.swift` a 598 lignes. Déplacer tel quel vers `SyncCoordinator+LocalChanges.swift` (`extension SyncCoordinator`) le bloc « Changements locaux » : `subscribeToLocalChanges()`, `onMain(_:)`, les deux `enqueue`, `makeRecord(for:)`. Rendre internes `host`, `driver`, `store`, `calendar`, `cancellables` et ces fonctions. TEST vert avant de continuer.

- [ ] **Step 3: `SyncSendFailures.swift`**

```swift
//
//  SyncSendFailures.swift
//  HydroBar
//
//  Que faire d'une fiche qu'iCloud n'a pas prise. CKSyncEngine ne réessaie
//  seul que les codes listés dans CKSyncEngine.h ; tout le reste est à la
//  charge de l'app, et ne doit pas se perdre en silence.
//

import CloudKit

enum SyncSendFailure: Equatable {
    /// Le moteur garde la fiche et la renvoie.
    case engineRetries
    /// Lot trop gros : on le réduit et on renvoie.
    case smallerBatch
    /// iCloud n'en veut pas : gardée ici, dite à l'utilisateur, retentée plus tard.
    case refused

    static func of(_ code: CKError.Code) -> SyncSendFailure {
        switch code {
        case .notAuthenticated, .accountTemporarilyUnavailable, .networkFailure, .networkUnavailable,
             .requestRateLimited, .serviceUnavailable, .zoneBusy, .operationCancelled:
            return .engineRetries
        case .limitExceeded:
            return .smallerBatch
        default:
            return .refused
        }
    }
}

/// Fiches par envoi. CKSyncEngine.h : au-delà de 250, `limitExceeded`.
enum BatchSize {
    static let initial = 200
    static let minimum = 25

    /// `nil` : on ne réduit plus.
    static func halved(_ size: Int) -> Int? {
        size > minimum ? max(size / 2, minimum) : nil
    }
}
```

`SyncStateStore` (clé `refusedRecordNames = "syncRefusedRecordNames"`, ajoutée à la liste de `clear()`) :

```swift
    /// Fiches refusées par iCloud, sans doublon, bornées comme la file
    /// d'attente : au-delà, le repère « tout renvoyer » prend le relais.
    var refusedRecordNames: [String] { defaults.stringArray(forKey: Key.refusedRecordNames) ?? [] }

    func addRefused(_ names: [String]) {
        let all = Set(refusedRecordNames).union(names).sorted()
        guard !names.isEmpty, all != refusedRecordNames else { return }
        if all.count > Self.pendingLimit { defaults.set(true, forKey: Key.pendingOverflow) }
        defaults.set(Array(all.prefix(Self.pendingLimit)), forKey: Key.refusedRecordNames)
    }

    func removeRefused(_ names: [String]) {
        let current = refusedRecordNames
        guard !current.isEmpty, !names.isEmpty else { return }
        let left = Set(current).subtracting(names).sorted()
        if left.count != current.count { defaults.set(left, forKey: Key.refusedRecordNames) }
    }
```

- [ ] **Step 4: Moteur**

`SyncEngineEvent` : `case zoneFetchFailed(CKError.Code)`. `SyncEngineDriving` : `/// Réduit les prochains lots ; false au plancher.` `func reduceBatchSize() -> Bool`. Dans `CloudSyncEngine` :

```swift
    /// Fiches par envoi, réduites si iCloud juge un lot trop gros.
    fileprivate private(set) var batchSize = BatchSize.initial

    func reduceBatchSize() -> Bool {
        guard let smaller = BatchSize.halved(batchSize) else { return false }
        batchSize = smaller
        return true
    }
```

(`nextRecordZoneChangeBatch` lit `owner.batchSize`.) Dans `translate`, sortir `.didFetchRecordZoneChanges` du groupe ignoré :

```swift
        case .didFetchRecordZoneChanges(let result):
            guard result.zoneID == RecordCodec.zoneID, let error = result.error else { return nil }
            return .zoneFetchFailed(error.code)
```

- [ ] **Step 5: Coordinateur**

```swift
    /// Dernière récupération ratée : tant qu'une autre n'a pas réussi, un envoi
    /// réussi ne suffit pas à se dire à jour.
    private var fetchFailure: CKError.Code?
```

`handle(_:)` :

```swift
        case .willFetch:
            fetchFailure = nil
            setState(.syncing)
        case .willSend:
            setState(.syncing)
        case .zoneFetchFailed(let code):
            // Zone pas encore créée : rien à recevoir, ce n'est pas un échec.
            guard code != .zoneNotFound, code != .userDeletedZone else { return }
            fetchFailure = code
            note(CKError(code))
        case .didFetch, .didSend:
            settle()
```

```swift
    private func settle() {
        guard driver.isRunning else { return }
        if let fetchFailure { return note(CKError(fetchFailure)) }
        let date = now()
        store.lastSync = date
        setState(idleState(lastSync: date))
    }

    /// Au repos : « À jour », sauf si iCloud refuse des fiches.
    private func idleState(lastSync: Date?) -> SyncState {
        store.refusedRecordNames.isEmpty ? .upToDate(lastSync: lastSync) : .error
    }
```

`settle()` remplace `markUpToDate()`. Dans `note(_:)`, la branche réseau devient `setState(idleState(lastSync: store.lastSync))`. Dans l'`init`, l'état initial d'une synchro permise devient, une fois les propriétés posées : `.error` si `store.refusedRecordNames` n'est pas vide, sinon comme aujourd'hui.

`fetch()` :

```swift
        fetchFailure = nil
        do {
            try await driver.fetchChanges()
            return fetchFailure == nil
        } catch {
            fetchFailure = (error as? CKError)?.code ?? .internalError
            if generation == runGeneration { note(error) }
            return false
        }
```

`sent(saved:failed:)` : après la boucle des fiches enregistrées, `store.removeRefused(saved.map(\.recordID.recordName))` ; `var refused: [CKRecord.ID] = []` et `var tooLarge: [CKRecord.ID] = []` à côté de `retry` ; le `default` devient :

```swift
            default:
                switch SyncSendFailure.of(failure.code) {
                case .engineRetries: break
                case .smallerBatch: tooLarge.append(failure.recordID)
                case .refused:
                    Self.logger.error("Fiche refusée par iCloud, code \(failure.code.rawValue, privacy: .public)")
                    refused.append(failure.recordID)
                }
```

```swift
        // Une réduction par lot refusé, pas une par fiche.
        if !tooLarge.isEmpty {
            if driver.reduceBatchSize() { retry += tooLarge } else { refused += tooLarge }
        }
        store.addRefused(refused.map(\.recordName))
```

avant `merge(serverRecords…)`. Ajouter `private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "sync")` et `import os` : jamais le nom d'une fiche dans le journal système. `receive(_:deletedIDs:)` appelle aussi `store.removeRefused(modified.map(\.recordID.recordName))` : si la version locale gagne, elle repart par `staleRemote`.

Renvoi, appelé dans `run(_:)` après `driver.start` et dans `syncNow()` quand le moteur tourne :

```swift
    /// Les fiches refusées repartent une fois par demande ; celles dont la
    /// donnée n'existe plus quittent la liste.
    private func resendRefused() {
        let ids = store.refusedRecordNames.map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) }
        let gone = ids.filter { makeRecord(for: $0) == nil }
        store.removeRefused(gone.map(\.recordName))
        driver.enqueueSaves(ids.filter { !gone.contains($0) })
    }
```

`requestFetchIfStale()` ne passe plus par `syncNow()` quand le moteur tourne : `Task { driver.isRunning ? await syncRound() : await start() }`. Le retour au premier plan ne renvoie donc pas une fiche refusée toutes les 30 secondes.

- [ ] **Step 6: Tampons croissants, « Non précisé », jour passé**

`IntakeLog.swift`, extension `Date` :

```swift
    /// Maintenant, mais jamais avant `previous` : une horloge en retard sur
    /// l'autre appareil ne doit pas faire perdre un geste plus récent.
    func after(_ previous: Date?) -> Date {
        max(wholeSeconds, previous?.addingTimeInterval(1) ?? .distantPast)
    }
```

- `SettingsSyncStore.noteLocalWrite` : `setStamp(now().after(stamp(forKey: key)), forKey: key)`.
- `HydrationStore.saveCustomDrink` : `saved.modifiedAt = now().after(log.customDrinks.first { $0.id == drink.id }?.modifiedAt)`.
- `HydrationStore.noteGoal` :

```swift
    /// Pose l'objectif d'une journée seulement s'il change (ou n'existe pas) :
    /// logguer une boisson ne doit pas redater un objectif réglé ailleurs. Un
    /// jour passé est daté de son début : un objectif réglé ce jour-là gagne.
    private func noteGoal(_ goalMl: Double, on date: Date) {
        let key = IntakeLog.dayKey(for: date, calendar: calendar)
        let previous = log.dayGoal(forKey: key)
        guard previous?.ml != goalMl else { return }
        let isToday = calendar.isDate(date, inSameDayAs: now())
        let setAt = isToday ? now().after(previous?.setAt) : calendar.startOfDay(for: date).wholeSeconds
        log.setGoal(goalMl, on: date, calendar: calendar, setAt: setAt)
    }
```

- `UsageReasonStore.setReason(nil)` : `defaults.set("", forKey: Self.reasonKey)`. Retirer la clé ne laissait rien à envoyer. `UsageReason(rawValue: "")` vaut `nil` : la lecture ne change pas, versions précédentes comprises.
- `applyPendingWidgetDrinks()` : remplacer `let goal = targetMl` et l'appel :

```swift
            // Un jour passé se juge sur l'objectif de ce jour-là.
            let isToday = journal.calendar.isDate(min(drink.date, now), inSameDayAs: now)
            let goal = isToday ? targetMl : clampedGoal(plannedGoal(on: drink.date))
            guard let event = journal.addPending(drink, goalMl: goal) else { continue }
```

- [ ] **Step 7: GREEN et commit**

Run: VERT. Les suites `SyncCoordinator*Tests` existantes doivent passer sans retouche, sauf une assertion qui daterait « À jour » après un échec : la corriger et le noter.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Synchro : refus d'iCloud gardés et affichés, lots de 200, « À jour » exact, tampons croissants

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 5: Clés de jour indépendantes du calendrier

`IntakeLog.dayKey` lit l'année du calendrier de l'utilisateur : en Thaïlande, le 15 septembre 2026 donne `2569-09-15`. Changer de calendrier, ou synchroniser avec un appareil grégorien, sépare les objectifs de leurs jours.

**Sans perte :** le journal est copié avant réécriture ; une clé qu'on ne sait pas convertir sans ambiguïté reste telle quelle ; deux clés pour un même jour gardent l'objectif le plus récent (`DayGoal.wins`), règle déjà en place. **Idempotent :** une clé convertie est dans la plage plausible, donc plus jamais convertie.

**Files:**
- Create: `HydroBarCore/DayKey.swift`
- Modify: `HydroBarCore/IntakeLog.swift`, `DailyCelebration.swift`, `DayPlan.swift`, `StreakPause.swift`, `SyncMerge.swift` ; `HydroBarShared/HydrationManager+Journal.swift`, `HydrationManager.swift` (init), `+Sync.swift`
- Test: `HydroBarTests/DayKeyTests.swift` (nouveau)

**Interfaces:**
- Consumes: `keepCopy(named:)` (Task 2)
- Produces: `DayKey.gregorian(like: Calendar) -> Calendar`, `DayKey.string(for:calendar:) -> String`, `DayKey.date(from:calendar:) -> Date?`, `DayKey.repaired(_:calendar:now:) -> String?` (`nil` : rien à changer), `DayKey.repairedJSON(_: Data, calendar:now:) -> Data?`, `DayKey.repairSettings(in:calendar:now:)`, `mutating IntakeLog.repairDayKeys(calendar:now:) -> Bool`

- [ ] **Step 1: Tests rouges**

```swift
//
//  DayKeyTests.swift
//  HydroBarTests
//
//  Une journée a la même clé quel que soit le calendrier de l'appareil.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct DayKeyTests {
    private func calendar(_ identifier: Calendar.Identifier) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = TimeZone(identifier: "Asia/Bangkok")!
        return calendar
    }

    private var day: Date {
        calendar(.gregorian).date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 9))!
    }

    @Test(arguments: [Calendar.Identifier.gregorian, .buddhist, .japanese, .persian, .hebrew, .islamicUmmAlQura])
    func everyCalendarGivesTheSameKey(_ identifier: Calendar.Identifier) throws {
        let user = calendar(identifier)
        #expect(IntakeLog.dayKey(for: day, calendar: user) == "2026-09-15")
        #expect(DailyCelebration.dayKey(for: day, calendar: user) == "2026-09-15")
        let back = try #require(DayPlan.date(fromKey: "2026-09-15", calendar: user))
        #expect(back == user.startOfDay(for: day))
    }

    @Test func oldKeysAreConvertedOnce() {
        let thai = calendar(.buddhist)
        #expect(DayKey.repaired("2569-09-15", calendar: thai, now: day) == "2026-09-15")
        #expect(DayKey.repaired("2026-09-15", calendar: thai, now: day) == nil)
        // L'utilisateur est repassé au calendrier grégorien depuis.
        #expect(DayKey.repaired("2569-09-15", calendar: calendar(.gregorian), now: day) == "2026-09-15")
        #expect(DayKey.repaired("0008-09-15", calendar: calendar(.gregorian), now: day) == "2026-09-15")
        #expect(DayKey.repaired("n'importe quoi", calendar: thai, now: day) == nil)
        #expect(DayKey.repaired("9999-01-01", calendar: thai, now: day) == nil)
    }

    @Test func goalsMoveToTheirRealDayAndTheNewestWins() {
        let old = DayGoal(ml: 1500, setAt: day)
        let recent = DayGoal(ml: 2500, setAt: day.addingTimeInterval(60))
        var log = IntakeLog(dailyGoals: ["2569-09-15": recent, "2026-09-15": old, "2569-09-16": old])
        #expect(log.repairDayKeys(calendar: calendar(.buddhist), now: day))
        #expect(log.dailyGoals == ["2026-09-15": recent, "2026-09-16": old])
        #expect(!log.repairDayKeys(calendar: calendar(.buddhist), now: day))
    }

    @Test func aReceivedOldKeyLandsOnItsRealDay() throws {
        let goal = DayGoal(ml: 1500, setAt: Date(timeIntervalSince1970: 1_790_000_000))
        let record = try #require(SyncMapper.record(for: .goal("2569-09-15"), in: IntakeLog(dailyGoals: ["2569-09-15": goal]),
                                                    setting: { _ in nil }))
        let outcome = SyncMerge.apply([record], to: IntakeLog(), settingKeys: [], localSetting: { _ in nil },
                                      calendar: calendar(.gregorian), now: day)
        #expect(outcome.log.dailyGoals == ["2026-09-15": goal])
    }

    @Test func settingsAreRepairedWhereverTheKeyIs() throws {
        let json = #"{"dayOverrides":{"2026-09-16":"off","2569-09-15":"off","2569-09-16":"work"},"leaveStart":"2569-09-20","note":"2569-09-15T10"}"#
        let repaired = try #require(DayKey.repairedJSON(Data(json.utf8), calendar: calendar(.buddhist), now: day))
        let object = try #require(try JSONSerialization.jsonObject(with: repaired) as? [String: Any])
        // Déjà une clé juste pour ce jour : elle reste.
        #expect(object["dayOverrides"] as? [String: String] == ["2026-09-15": "off", "2026-09-16": "off"])
        #expect(object["leaveStart"] as? String == "2026-09-20")
        #expect(object["note"] as? String == "2569-09-15T10")
        #expect(DayKey.repairedJSON(repaired, calendar: calendar(.buddhist), now: day) == nil)
    }
}
```

Run: `-only-testing:HydroBarTests/DayKeyTests`. Expected: échec de compilation (`cannot find 'DayKey' in scope`).

- [ ] **Step 2: `DayKey.swift`**

```swift
//
//  DayKey.swift
//  HydroBarCore
//
//  La clé d'une journée, `yyyy-MM-dd`, toujours en calendrier grégorien et
//  dans le fuseau de l'appareil. Les premières versions prenaient l'année du
//  calendrier de l'utilisateur (2569 en Thaïlande) : `repaired` les convertit.
//

import Foundation

enum DayKey {
    /// Une année hors de cette plage ne vient pas du calendrier grégorien :
    /// HydroBar n'existait pas avant 2025.
    private static let plausibleYears = 2025...2200

    /// Calendriers qu'un système propose par défaut selon la région.
    private static let regionalCalendars: [Calendar.Identifier] = [.buddhist, .japanese, .republicOfChina, .persian, .hebrew, .indian]

    static func gregorian(like calendar: Calendar) -> Calendar {
        guard calendar.identifier != .gregorian else { return calendar }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }

    static func string(for date: Date, calendar: Calendar) -> String {
        let parts = gregorian(like: calendar).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func date(from key: String, calendar: Calendar) -> Date? {
        guard let parts = components(of: key) else { return nil }
        return gregorian(like: calendar).date(from: parts)
    }

    /// La clé grégorienne d'une clé écrite dans un autre calendrier ; `nil` si
    /// elle est déjà juste, ou si on ne sait pas la lire sans deviner.
    static func repaired(_ key: String, calendar: Calendar, now: Date = Date()) -> String? {
        guard let parts = components(of: key), let year = parts.year, !plausibleYears.contains(year) else { return nil }
        // Le calendrier actuel de l'utilisateur d'abord, puis les autres, à
        // condition qu'un seul donne une date récente.
        if calendar.identifier != .gregorian, let own = convert(parts, from: calendar, now: now) { return own }
        let candidates = Set(regionalCalendars.compactMap { identifier -> String? in
            var other = Calendar(identifier: identifier)
            other.timeZone = calendar.timeZone
            return convert(parts, from: other, now: now)
        })
        return candidates.count == 1 ? candidates.first : nil
    }

    private static func convert(_ parts: DateComponents, from calendar: Calendar, now: Date) -> String? {
        var parts = parts
        parts.era = calendar.component(.era, from: now)
        // Pas plus d'un an devant (congés prévus), jamais avant 2025.
        guard let date = calendar.date(from: parts), date < now.addingTimeInterval(400 * 86_400) else { return nil }
        let key = string(for: date, calendar: calendar)
        guard let year = components(of: key)?.year, plausibleYears.contains(year) else { return nil }
        return key
    }

    private static func components(of key: String) -> DateComponents? {
        guard key.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil else { return nil }
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return DateComponents(year: parts[0], month: parts[1], day: parts[2])
    }

    // MARK: - Réglages

    /// Réglages synchronisés dont le JSON contient des clés de jour.
    private static let settingKeys = ["dayPlan", StreakPauseStore.key, ActiveChallenge.key, ChallengeHistory.key, GoalBonusState.key]

    /// Avant l'observation des réglages : une réparation n'est pas un geste de
    /// l'utilisateur, elle ne reçoit pas de nouveau tampon.
    static func repairSettings(in defaults: UserDefaults, calendar: Calendar, now: Date = Date()) {
        for key in settingKeys {
            if let data = defaults.data(forKey: key), let repaired = repairedJSON(data, calendar: calendar, now: now) {
                defaults.set(repaired, forKey: key)
            } else if let text = defaults.string(forKey: key), !text.isEmpty,
                      let repaired = repairedJSON(Data(text.utf8), calendar: calendar, now: now) {
                defaults.set(String(data: repaired, encoding: .utf8), forKey: key)
            }
        }
    }

    /// `nil` : rien à changer.
    static func repairedJSON(_ data: Data, calendar: Calendar, now: Date = Date()) -> Data? {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
        var changed = false
        let result = repair(object, calendar: calendar, now: now, changed: &changed)
        guard changed else { return nil }
        return try? JSONSerialization.data(withJSONObject: result, options: [.sortedKeys])
    }

    private static func repair(_ value: Any, calendar: Calendar, now: Date, changed: inout Bool) -> Any {
        switch value {
        case let text as String:
            guard let key = repaired(text, calendar: calendar, now: now) else { return text }
            changed = true
            return key
        case let list as [Any]:
            return list.map { repair($0, calendar: calendar, now: now, changed: &changed) }
        case let object as [String: Any]:
            var result: [String: Any] = [:]
            for (key, item) in object {
                let item = repair(item, calendar: calendar, now: now, changed: &changed)
                guard let better = repaired(key, calendar: calendar, now: now) else {
                    result[key] = item
                    continue
                }
                changed = true
                // Ce jour a déjà une clé juste : c'est elle qui compte.
                if object[better] == nil { result[better] = item }
            }
            return result
        default:
            return value
        }
    }
}
```

- [ ] **Step 3: Brancher**

- `IntakeLog.dayKey(for:calendar:)` et `DailyCelebration.dayKey(for:calendar:)` : `DayKey.string(for: date, calendar: calendar)`.
- `DayPlan.date(fromKey:calendar:)` et `StreakPauses.date(fromDayKey:calendar:)` : `DayKey.date(from: key, calendar: calendar)`.
- `IntakeLog` :

```swift
    /// Clés écrites dans le calendrier de l'utilisateur par les premières
    /// versions. - Returns: `true` si quelque chose a changé.
    mutating func repairDayKeys(calendar: Calendar, now: Date) -> Bool {
        var changed = false
        for (key, goal) in dailyGoals {
            guard let better = DayKey.repaired(key, calendar: calendar, now: now) else { continue }
            dailyGoals[key] = nil
            mergeGoal(goal, forKey: better)
            changed = true
        }
        return changed
    }
```

- `SyncMerge.apply` gagne deux paramètres en fin de liste, `calendar: Calendar = .current, now: Date = Date()`, et son cas `.goal` :

```swift
            case .goal(let dayKey, let goal):
                // Fiche d'une version antérieure, sous un autre calendrier.
                let key = DayKey.repaired(dayKey, calendar: calendar, now: now) ?? dayKey
                note(outcome.log.mergeGoal(goal, forKey: key), ref: .goal(key), in: &outcome)
```

L'ancienne fiche reste dans iCloud, sans effet. La fiche au bon nom part au prochain démarrage par `uploadUnknownRecords()`, qui envoie tout ce qu'iCloud ne connaît pas.

- `HydrationManager+Journal.swift` :

```swift
    /// Avant `settingsSync.startObserving()`.
    func repairDayKeysIfNeeded() {
        DayKey.repairSettings(in: .standard, calendar: .current)
        guard isJournalAvailable, !journal.isReadOnly else { return }
        var repaired = journal.log
        guard repaired.repairDayKeys(calendar: .current, now: Date()),
              logFile.keepCopy(named: "intakeLog.before-daykeys.json") else { return }
        journal.replaceLog(repaired, persist: true)
        publishJournal()
    }
```

Appelée dans l'`init` juste après `migrateLegacyPresetsIfNeeded()`, et dans `reloadJournalIfUnavailable()` après `loadLog()`. Dans `remoteSettingsDidChange()`, après `objectWillChange.send()` : `DayKey.repairSettings(in: .standard, calendar: .current)` (l'observation est alors active, donc la version réparée repart avec un tampon plus récent ; deux appareils réparent de la même façon et s'arrêtent là).

Limite à écrire dans le commit : un appareil resté sur l'ancienne version et dans un calendrier non grégorien continue d'écrire ses clés, réparées à la réception.

- [ ] **Step 4: GREEN et commit**

Run: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Clés de jour toujours grégoriennes, anciennes clés converties sans perte

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 6: Des rappels à l'heure de l'horloge

« 8 h » est calculé comme minuit plus huit heures : le jour du passage à l'heure d'été, les rappels sont décalés d'une heure. Les déclencheurs sont des durées : après un vol, ils sonnent à l'ancienne heure. Et un défi commencé un jour sans minuit (Le Caire) décale toute sa semaine.

**Files:**
- Create: `HydroBarCore/DayMath.swift`, `HydroBarCore/ReminderTrigger.swift`
- Modify: `HydroBarCore/ReminderPlanner.swift`, `ReminderPlanner+Programs.swift`, `ReminderContent.swift`, `Challenge.swift` ; `HydroBarUI/TodayComponents.swift` ; `HydroBarShared/HydrationManager+Notifications.swift`, `HydrationManager.swift` (`setupTimers`)
- Test: `HydroBarTests/ClockChangeTests.swift` (nouveau)

**Interfaces:**
- Consumes: `ActiveWindow.wallClock(hour:on:calendar:) -> Date?` (existe)
- Produces: `DayMath.day(_ offset: Int, after: Date, calendar:) -> Date?` (début de jour), `DayMath.days(from:to:calendar:) -> Int`, `ReminderTrigger.make(at: Date, now: Date, calendar:) -> UNNotificationTrigger`

- [ ] **Step 1: Tests rouges**

```swift
//
//  ClockChangeTests.swift
//  HydroBarTests
//
//  Changement d'heure, jour sans minuit, voyage : les heures restent celles
//  de l'horloge.
//

import Foundation
import Testing
import UserNotifications
@testable import HydroBar

@Suite struct ClockChangeTests {
    private func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private func date(_ calendar: Calendar, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute))!
    }

    private func makeContext(now: Date, _ calendar: Calendar) -> ReminderPlanner.Context {
        ReminderPlanner.Context(now: now, lastDrink: now, intervalMinutes: 60, activeStartHour: 8, activeEndHour: 22,
                                goalReachedToday: false, behindPace: false, notBefore: nil, calendar: calendar)
    }

    /// Paris : 28 mars 2027 (23 h dans la journée) et 31 octobre 2027 (25 h).
    @Test(arguments: [(3, 28), (10, 31)])
    func activeHoursFollowTheClock(_ month: Int, _ day: Int) throws {
        let paris = calendar("Europe/Paris")
        let early = date(paris, month, day, 4)
        let context = makeContext(now: early, paris)
        #expect(ReminderPlanner.upcoming(context, limit: 1) == [date(paris, month, day, 8)])
        #expect(ReminderPlanner.wakeDate(context, firstIntakeToday: nil) == date(paris, month, day, 8))
        #expect(ReminderPlanner.bedtimeDate(context, lead: 3600) == date(paris, month, day, 21))
        let content = ReminderContent.Day(currentMl: 0, targetMl: 2000, startHour: 8, endHour: 22)
        let last = try #require(ReminderContent.lastCallDate(now: early, day: content, calendar: paris))
        #expect(last == date(paris, month, day, 22).addingTimeInterval(-ReminderContent.lastCallLead))
    }

    /// Le Caire : le 30 avril 2027 commence à 1 h.
    @Test func aChallengeSurvivesADayWithoutMidnight() {
        let cairo = calendar("Africa/Cairo")
        let start = cairo.startOfDay(for: date(cairo, 4, 30, 12))
        #expect(cairo.component(.hour, from: start) == 1)
        #expect(Challenge.phase(start: start, now: date(cairo, 5, 1, 0, 30), calendar: cairo) == .running(dayIndex: 1))
        let glass = IntakeEvent(date: date(cairo, 5, 1, 9), amountMl: 2000)
        let states = Challenge.evaluate(.regularDays, log: IntakeLog(events: [glass]), start: start, now: date(cairo, 5, 1, 12),
                                        activeHours: { _ in Challenge.Day(startHour: 8, endHour: 22, goalMl: 2000) },
                                        calendar: cairo)
        #expect(Array(states.prefix(3)) == [.missed, .done, .future])
    }

    @Test func triggersCarryTheClockTime() throws {
        let paris = calendar("Europe/Paris")
        let now = date(paris, 5, 10, 8)
        let trigger = ReminderTrigger.make(at: date(paris, 5, 10, 10, 30), now: now, calendar: paris)
        let components = try #require(trigger as? UNCalendarNotificationTrigger).dateComponents
        #expect(components.hour == 10 && components.minute == 30 && components.day == 10)
        // Sans fuseau : après un vol, 10 h 30 reste 10 h 30.
        #expect(components.timeZone == nil)
        #expect(!trigger.repeats)
        #expect(ReminderTrigger.make(at: now.addingTimeInterval(1), now: now, calendar: paris) is UNTimeIntervalNotificationTrigger)
    }
}
```

Run: `-only-testing:HydroBarTests/ClockChangeTests`. Expected: échec de compilation (`cannot find 'ReminderTrigger' in scope`). Mettre ce test-là de côté montre le vrai rouge des deux autres : 9 h au lieu de 8 h, `.running(dayIndex: 0)`.

- [ ] **Step 2: `DayMath.swift` et `ReminderTrigger.swift`**

```swift
import Foundation

/// Compter des jours sans dépendre de minuit : certains pays le sautent le
/// jour du passage à l'heure d'été.
enum DayMath {
    private static func noon(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: calendar.startOfDay(for: date)) ?? date
    }

    /// Début du jour situé `offset` jours après celui de `start`.
    static func day(_ offset: Int, after start: Date, calendar: Calendar) -> Date? {
        calendar.date(byAdding: .day, value: offset, to: noon(start, calendar)).map(calendar.startOfDay(for:))
    }

    static func days(from start: Date, to end: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: noon(start, calendar), to: noon(end, calendar)).day ?? 0
    }
}
```

```swift
import Foundation
import UserNotifications

/// Déclencheur d'un rappel à l'heure de l'horloge : après un changement de
/// fuseau, un rappel de 10 h 30 sonne à 10 h 30, pas à l'heure du départ.
enum ReminderTrigger {
    static func make(at date: Date, now: Date, calendar: Calendar) -> UNNotificationTrigger {
        let delay = date.timeIntervalSince(now)
        let interval = UNTimeIntervalNotificationTrigger(timeInterval: max(delay, 1), repeats: false)
        // Trop proche pour une heure à la seconde : elle serait déjà passée.
        guard delay >= 2 else { return interval }
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }
}
```

- [ ] **Step 3: Brancher**

- Remplacer chaque `calendar.date(byAdding: .hour, value: X, to: day)` par `ActiveWindow.wallClock(hour: X, on: day, calendar: calendar)` : `ReminderPlanner.intoActiveHours` (2), `wakeDate` (1), `bedtimeDate` (2), `ReminderContent.lastCallDate` et `endOfDay` (2), `DayKindChip.summary` dans `TodayComponents.swift` (2). Ne pas toucher la démo de `DrinkBreakdown` ni le générateur de débogage.
- `Challenge.evaluate` : `guard let day = DayMath.day(offset, after: firstDay, calendar: calendar), day <= today`. `startDay` : `DayMath.day(1, after: today, calendar: calendar) ?? today`. `phase` : `let index = DayMath.days(from: start, to: now, calendar: calendar)`. `record` : `DayMath.day(length - 1, after: progress.start, calendar: calendar)`.
- `add(reminder:…)` :

```swift
        // Déclencheurs non répétitifs : un intervalle fixe répété ignorait la
        // plage active et l'objectif atteint.
        var trigger = ReminderTrigger.make(at: date, now: now, calendar: .current)
        if let planned = (trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate(),
           abs(planned.timeIntervalSince(date)) > 1 {
            // Heure qui existe deux fois (passage à l'heure d'hiver) ou calendrier
            // que le système relit autrement : la durée, elle, est exacte.
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(date.timeIntervalSince(now), 1), repeats: false)
        }
```

- `setupTimers()`, avec l'observateur de changement de jour :

```swift
        // Voyage : la plage active et le jour suivent la nouvelle heure.
        center.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.rollOverIfNewDay()
            if self.remindersActive { self.scheduleNotifications() }
        }
```

- [ ] **Step 4: GREEN et commit**

Run: VERT, dont `ReminderPlannerTests`, `ReminderScheduleTests` et les suites `Challenge*` sans changement.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Rappels et défis justes aux changements d'heure et de fuseau

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 7: Maintien interrompu et unité changée pendant la saisie

Sur iPhone, un geste annulé par le système (défilement, alerte) n'appelle pas `onEnded` : l'eau continue de couler sans plafond. Et changer d'unité pendant une saisie relit « 2500 » dans la nouvelle unité.

**Files:**
- Modify: `HydroBarCore/HoldToAdd.swift`, `HydroBarCore/NumberInput.swift` ; `HydroBarShared/HydrationManager.swift` (session de maintien) ; `HydroBariOS/HoldToAddButton.swift` ; `HydroBar/MainView.swift` ; `HydroBarUI/ValidatedNumberField.swift`
- Modify (paramètre `unit:`) : `HydroBarUI/OnboardingView+iOS.swift` (2 champs), `HydroBarUI/OnboardingView.swift` (2), `HydroBariOS/AmountRow.swift`, `HydroBar/HydrationSettingsPage.swift`, `HydroBar/SettingsView.swift` (`AmountField`)
- Test: `HydroBarTests/HoldToAddTests.swift`, `NumberInputTests.swift`

**Interfaces:**
- Produces: `HoldToAdd.sessionLimitMl: Double` = 2 000, `HoldToAdd.poured(from: Double, adding: Double) -> Double`, `NumberInput.converted(_ text: String, from: AppUnit, to: AppUnit, locale: Locale = .current) -> String?`, `ValidatedNumberField.unit: AppUnit?`

Comportement voulu : un maintien annulé **garde** ce qui a été versé (l'utilisateur l'a vu monter, et « Annuler » est proposé). Au plafond, le niveau s'arrête mais le geste reste ouvert jusqu'au relâchement.

- [ ] **Step 1: Tests rouges**

```swift
@Test func aHoldNeverPoursPastItsLimit() {
    #expect(HoldToAdd.poured(from: 0, adding: 10) == 10)
    #expect(HoldToAdd.poured(from: HoldToAdd.sessionLimitMl - 5, adding: 10) == HoldToAdd.sessionLimitMl)
    #expect(HoldToAdd.poured(from: HoldToAdd.sessionLimitMl, adding: 10) == HoldToAdd.sessionLimitMl)
    #expect(HoldToAdd.poured(from: 100, adding: -10) == 100)
    #expect(HydrationLimits.single.contains(HoldToAdd.sessionLimitMl))
}
```

```swift
@Test func aTypedAmountFollowsTheUnit() {
    let fr = Locale(identifier: "fr_FR")
    #expect(NumberInput.converted("2500", from: .ml, to: .cl, locale: fr) == "250")
    #expect(NumberInput.converted("2,5", from: .liter, to: .ml, locale: fr) == "2500")
    #expect(NumberInput.converted("", from: .ml, to: .cl, locale: fr) == nil)
    #expect(NumberInput.converted("abc", from: .ml, to: .cl, locale: fr) == nil)
}
```

Run: `-only-testing:HydroBarTests/HoldToAddTests -only-testing:HydroBarTests/NumberInputTests` (si ces fichiers n'ont pas de `@Suite`, lancer TEST entier). Expected: échec de compilation (`has no member 'poured'`).

- [ ] **Step 2: Core**

```swift
    /// Un maintien s'arrête là : au-delà, c'est un doigt oublié, pas un verre.
    static let sessionLimitMl: Double = 2_000

    static func poured(from total: Double, adding ml: Double) -> Double {
        min(total + max(ml, 0), sessionLimitMl)
    }
```

```swift
    /// Un nombre en cours de saisie, relu dans la nouvelle unité. `nil` : il
    /// n'y a rien de lisible à convertir.
    static func converted(_ text: String, from old: AppUnit, to new: AppUnit, locale: Locale = .current) -> String? {
        guard let value = parse(text, locale: locale) else { return nil }
        return fieldText(new.fromMl(old.toMl(value)), fractionDigits: new.inputFractionDigits, locale: locale)
    }
```

- [ ] **Step 3: Manager**

`addHeldWater` ne recalcule plus l'historique et la série vingt fois par seconde :

```swift
    func addHeldWater(_ ml: Double) {
        guard let total = holdSessionTotal else { return }
        let poured = HoldToAdd.poured(from: total, adding: ml)
        guard poured > total else { return }
        holdSessionTotal = poured
        holdTotalMl = poured
        // Seul l'anneau suit ; `endHoldSession` recalcule tout.
        currentMl += (poured - total) * holdDrink.factor
    }
```

`beginHoldSession` commence par `if holdSessionTotal != nil { endHoldSession() }` : une session ouverte n'est jamais effacée sans être notée.

- [ ] **Step 4: iPhone**

Dans `HoldToAddButton`, le geste devient :

```swift
    /// Remis à faux par le système quand le geste finit **ou est annulé** :
    /// `onEnded`, lui, n'est pas appelé dans le second cas.
    @GestureState private var isPressed = false
```

```swift
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isPressed) { _, state, _ in state = true }
            )
            .onChange(of: isPressed) { _, pressed in
                if pressed { start() } else { stop() }
            }
```

`onDisappear`, l'arrêt au changement de `scenePhase` et l'action VoiceOver ne changent pas. Au plafond, ne plus faire monter l'haptique : dans le minuteur, `guard total > lastTotal else { return HapticsService.shared.stopHold() }` juste après la lecture de `total`.

- [ ] **Step 5: Mac**

`HoldButtonNSView` : un appui VoiceOver suivi d'un vrai clic ne doit pas être coupé par l'arrêt différé du premier.

```swift
    private var session = 0

    override func mouseDown(with event: NSEvent) {
        session += 1
        onPress?()
    }

    override func accessibilityPerformPress() -> Bool {
        session += 1
        let current = session
        onPress?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, self.session == current else { return }
            self.onRelease?()
        }
        return true
    }
```

`MainContentView` : remplacer `Self.gulpMl` et `Self.tickInterval` par `HoldToAdd.gulpMl` et `HoldToAdd.tickInterval` (mêmes valeurs), et retirer les deux constantes et la phrase d'en-tête de `HoldToAdd.swift` qui dit que le Mac garde les siennes.

- [ ] **Step 6: Champ**

```swift
    /// Unité de la valeur, pour un volume : si elle change pendant la saisie,
    /// le nombre tapé est converti au lieu d'être relu dans la nouvelle.
    var unit: AppUnit?
```

```swift
    /// Dernier texte posé par le champ lui-même : le distingue d'une saisie.
    @State private var shownText = ""

    private func show(_ newText: String) {
        text = newText
        shownText = newText
    }
```

Remplacer les affectations de `text` par `show(…)` (`onAppear`, `onChange(of: value)`, `commit`), et ajouter **avant** `.onChange(of: value)` :

```swift
                    .onChange(of: unit) { old, new in
                        guard let old, let new, old != new else { return }
                        if text != shownText, let converted = NumberInput.converted(text, from: old, to: new) {
                            // Reste une saisie : bornée et écrite à la validation.
                            text = converted
                        } else {
                            show(currentText)
                        }
                    }
```

Passer `unit: manager.selectedUnit` aux sept champs de volume listés ; `RemindersSettingsForm` et `RemindersSettingsPage` (minutes) ne passent rien.

- [ ] **Step 7: GREEN, essai, commit**

Run: VERT. Au simulateur « HydroBar Shots » : Réglages, objectif, taper 1800 en ml, passer en cl sans valider → 180 ; valider → 180 cl.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Maintien arrêté avec le geste et plafonné, saisie convertie au changement d'unité

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 8: Intents, widget, Centre de contrôle et gourde

« Annuler la dernière boisson » annule la dernière **action** : après une suppression, Siri remet une boisson. Les intents répondent sur un état non rattrapé. La touche du Centre de contrôle garde l'ancien volume. Après une gourde finie, le bouton d'une notification ne fait plus rien.

**Files:**
- Modify: `HydroBarCore/HydrationStore.swift`, `Bottle.swift`, `AppGroupStore.swift` ; `HydroBarIntents/HydroBarIntents.swift` ; `HydroBarWidget/AddWaterIntent.swift`, `AddWaterControl.swift` ; `HydroBarShared/HydrationManager+Features.swift`, `+Notifications.swift`, `+Widget.swift`, `+Journal.swift`
- Test: `HydroBarTests/OutsideActionTests.swift` (nouveau)

**Interfaces:**
- Consumes: `HydrationManager.reloadJournalIfUnavailable()` (Task 2)
- Produces: `HydrationStore.removeLatestToday() -> IntakeEvent?`, `HydrationManager.removeLatestDrinkToday() -> IntakeEvent?`, `HydrationManager.prepareForOutsideAction()`
- Produces: `HydrationSnapshot.adding(ml:drinkID:now:calendar:) -> HydrationSnapshot?`, `HydrationSnapshot.maxTapMl` = 5 000, `WidgetKeys.widgetKind`, `WidgetKeys.controlKind`
- Produces: `Bottle.isFinished(drunkMl:capacityMl:) -> Bool`, `Bottle.current(stored:events:on:calendar:) -> Int`, `Bottle.next(toward:bottle:drunkMl:capacityMl:) -> (bottle: Int, amountMl: Double)?`

- [ ] **Step 1: Tests rouges**

```swift
//
//  OutsideActionTests.swift
//  HydroBarTests
//
//  Ce qui se fait sans ouvrir l'app : Siri, widget, notification.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct OutsideActionTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func makeStore(_ events: [IntakeEvent]) -> HydrationStore {
        HydrationStore(log: IntakeLog(events: events), calendar: utc, now: { self.at(15, 18) })
    }

    // MARK: Annuler la dernière boisson

    @Test func theLatestDrinkGoesEvenAfterADeletion() {
        let morning = IntakeEvent(date: at(15, 9), amountMl: 250)
        let noon = IntakeEvent(date: at(15, 12), amountMl: 500)
        let store = makeStore([morning, noon])
        store.remove(id: morning.id)
        #expect(store.removeLatestToday()?.id == noon.id)
        #expect(store.todayTotal == 0)
        #expect(store.removeLatestToday() == nil)
    }

    @Test func yesterdayAndMigratedTotalsAreLeftAlone() {
        let store = makeStore([IntakeEvent(date: at(14, 20), amountMl: 250),
                           IntakeEvent(date: at(15, 12), amountMl: 900, isAggregate: true)])
        #expect(store.removeLatestToday() == nil)
    }

    @Test func theRemovalCanBeUndoneInTheApp() {
        let store = makeStore([IntakeEvent(date: at(15, 9), amountMl: 250)])
        store.removeLatestToday()
        #expect(store.undo())
        #expect(store.todayTotal == 250)
    }

    // MARK: Instantané

    private func snapshot(_ current: Double) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: current, targetMl: 2000, unit: "cl", lastUpdated: at(15, 9),
                          weekHistory: [HistoryEntrySnapshot(date: at(14, 0), amountMl: 1500, targetMl: 2000),
                                        HistoryEntrySnapshot(date: at(15, 0), amountMl: current, targetMl: 2000)],
                          drinks: [SnapshotDrink(id: "coffee", name: "Café", symbol: "cup.and.saucer.fill", tintHex: 0, factor: 0.8)])
    }

    @Test func aTapUpdatesTheRingAndTodaysCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: "coffee", now: at(15, 10), calendar: utc))
        #expect(updated.currentMl == 700)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 700])
        #expect(updated.lastUpdated == at(15, 10))
    }

    @Test func aTapAfterMidnightStartsANewCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: nil, now: at(16, 1), calendar: utc))
        #expect(updated.currentMl == 250)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 500, 250])
    }

    @Test(arguments: [0, -10, 5_001, Double.nan, .infinity])
    func anAbsurdTapIsRefused(_ ml: Double) {
        #expect(snapshot(0).adding(ml: ml, drinkID: nil, now: at(15, 10), calendar: utc) == nil)
        #expect(HydrationSnapshot.maxTapMl == HydrationLimits.single.upperBound)
    }

    // MARK: Gourde

    @Test func aLevelOnAFinishedBottleOpensTheNext() throws {
        let half = try #require(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 750))
        #expect(half.bottle == 2 && half.amountMl == 375)
        let same = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 375, capacityMl: 750))
        #expect(same.bottle == 1 && same.amountMl == 375)
        #expect(Bottle.next(toward: 0.25, bottle: 1, drunkMl: 375, capacityMl: 750) == nil)
    }

    @Test func theBottleNumberFollowsTheJournal() {
        let events = [IntakeEvent(date: at(15, 9), amountMl: 750, bottle: 1),
                      IntakeEvent(date: at(15, 11), amountMl: 200, bottle: 3),
                      IntakeEvent(date: at(14, 11), amountMl: 200, bottle: 7)]
        #expect(Bottle.current(stored: 1, events: events, on: at(15, 12), calendar: utc) == 3)
        #expect(Bottle.current(stored: 4, events: events, on: at(15, 12), calendar: utc) == 4)
        #expect(Bottle.current(stored: 1, events: [], on: at(15, 12), calendar: utc) == 1)
    }
}
```

Run: `-only-testing:HydroBarTests/OutsideActionTests`. Expected: échec de compilation (`has no member 'removeLatestToday'`).

- [ ] **Step 2: Core**

```swift
    /// « Annuler la dernière boisson » : la prise la plus récente du jour, quel
    /// que soit l'appareil ou l'ordre des gestes. Un total repris de la v1
    /// n'est pas une boisson.
    @discardableResult
    func removeLatestToday() -> IntakeEvent? {
        rollOverIfNewDay()
        guard let latest = log.events(on: now(), calendar: calendar).last(where: { !$0.isAggregate }) else { return nil }
        return remove(id: latest.id)
    }
```

```swift
    static func isFinished(drunkMl: Double, capacityMl: Double) -> Bool {
        capacityMl > 0 && drunkMl / capacityMl >= 0.999
    }

    /// Le numéro noté aujourd'hui, ou un plus grand déjà dans le journal (autre
    /// appareil, notification).
    static func current(stored: Int, events: [IntakeEvent], on day: Date, calendar: Calendar) -> Int {
        let logged = events.filter { calendar.isDate($0.date, inSameDayAs: day) }.compactMap(\.bottle).max() ?? 1
        return max(stored, logged, 1)
    }

    /// Prise à noter pour atteindre `fraction`. Une gourde finie laisse place à
    /// la suivante ; `nil` si le niveau est déjà atteint.
    static func next(toward fraction: Double, bottle: Int, drunkMl: Double,
                     capacityMl: Double) -> (bottle: Int, amountMl: Double)? {
        let finished = isFinished(drunkMl: drunkMl, capacityMl: capacityMl)
        let drunk = finished ? 0 : drunkMl
        guard let amount = amountToReach(fraction: fraction, drunkMl: drunk, capacityMl: capacityMl) else { return nil }
        return (finished ? bottle + 1 : bottle, amount)
    }
```

`AppGroupStore.swift` :

```swift
extension HydrationSnapshot {
    /// Même borne que l'app (`HydrationLimits.single`), que le widget ne compile pas.
    static let maxTapMl: Double = 5_000

    /// L'instantané après une touche du widget, en attendant que l'app note la
    /// prise : total et case du jour avancent ensemble. `nil` : quantité refusée.
    func adding(ml: Double, drinkID: String?, now: Date, calendar: Calendar = .current) -> HydrationSnapshot? {
        guard ml.isFinite, ml > 0, ml <= Self.maxTapMl else { return nil }
        // Un verre ajouté après minuit ne s'additionne pas au total d'hier.
        let base = asOf(now, calendar: calendar)
        let factor = drinkID.flatMap { id in drinks?.first { $0.id == id }?.factor } ?? 1
        let total = base.currentMl + ml * factor
        var week = weekHistory.filter { !calendar.isDate($0.date, inSameDayAs: now) }
        week.append(HistoryEntrySnapshot(date: calendar.startOfDay(for: now), amountMl: total, targetMl: targetMl))
        return HydrationSnapshot(currentMl: total, targetMl: targetMl, unit: unit, lastUpdated: now,
                                 weekHistory: Array(week.suffix(7)), presetsMl: presetsMl, presets: presets,
                                 drinks: drinks, streak: base.streak, ringTheme: ringTheme)
    }
}
```

`WidgetKeys` : `static let widgetKind = "HydroBarWidget"` et `static let controlKind = "com.adxcool.HydroBar.AddWaterControl"`, utilisés partout où ces chaînes sont écrites.

- [ ] **Step 3: Widget**

`AddWaterIntent.perform()` :

```swift
        let now = Date()
        guard let updated = AppGroupStore.read().adding(ml: amountMl, drinkID: drink?.id, now: now) else { return .result() }
        AppGroupStore.write(updated)
        // L'heure du tap voyage avec la prise : l'app peut ne l'appliquer que
        // des heures plus tard (iPhone suspendu).
        AppGroupStore.addPendingDrink(amountMl, drinkID: drink?.id, at: now)
        AppGroupStore.postWidgetDidAddWater()
        // Depuis le Centre de contrôle, rien d'autre ne redessine le widget.
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKeys.widgetKind)
        return .result()
```

`writeWidgetSnapshot()` : lire `let previous = AppGroupStore.read()` une fois, garder le nouvel instantané dans `let snapshot`, puis après l'écriture :

```swift
        // La touche du Centre de contrôle affiche la première touche de l'app.
        #if compiler(>=6.2)
        if #available(macOS 26.0, iOS 18.0, *),
           previous.widgetPresets.first != snapshot.widgetPresets.first || previous.unit != snapshot.unit {
            ControlCenter.shared.reloadControls(ofKind: WidgetKeys.controlKind)
        }
        #endif
```

- [ ] **Step 4: Rattrapage commun et gourde**

`HydrationManager+Journal.swift` :

```swift
    /// Avant d'agir ou de répondre depuis Siri, Raccourcis ou une notification :
    /// l'app a pu dormir depuis hier, et des touches du widget attendre.
    func prepareForOutsideAction() {
        reloadJournalIfUnavailable()
        rollOverIfNewDay()
        applyPendingWidgetDrinks()
    }

    @discardableResult
    func removeLatestDrinkToday() -> IntakeEvent? {
        prepareForOutsideAction()
        guard let removed = journal.removeLatestToday() else { return nil }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
        return removed
    }
```

`handleNotificationAction` commence par `prepareForOutsideAction()`. `HydrationManager+Features.swift` :

```swift
    var currentBottle: Int {
        let now = Date()
        let stored = bottleDayKey == IntakeLog.dayKey(for: now, calendar: .current) ? bottleNumber : 1
        return Bottle.current(stored: stored, events: log.events, on: now, calendar: .current)
    }

    /// Enregistre ce qui manque pour que la gourde soit à `fraction`. Finie,
    /// elle laisse place à la suivante.
    func setBottleLevel(_ fraction: Double) {
        guard let next = Bottle.next(toward: fraction, bottle: currentBottle, drunkMl: bottleDrunkMl,
                                     capacityMl: bottleCapacityMl) else { return }
        addWater(amount: next.amountMl, bottle: next.bottle)
    }
```

`BottleView` garde son affichage de gourde finie et son bouton « Nouvelle gourde » : il utilise `Bottle.isFinished` à la place de son seuil, rien d'autre.

- [ ] **Step 5: Intents**

- `HydroBarIntentError.notLogged` → `"Nothing was logged. Open HydroBar to see why."`.
- Chaque `perform()` appelle `manager.prepareForOutsideAction()` juste après avoir pris `HydrationManager.shared` (avant de lire les touches pour `LogPresetIntent`).
- `LogWaterIntent` : `guard manager.addWater(amount: ml) != nil else { throw HydroBarIntentError.notLogged }` ; `LogPresetIntent` : même garde sur `manager.add(…)`.
- `UndoLastDrinkIntent` : `guard manager.removeLatestDrinkToday() != nil else { throw HydroBarIntentError.nothingToUndo }`, description `"Removes the most recent drink logged today in HydroBar."`. ⌘Z, plaques, lien `hydrobar://undo` et raccourci global gardent `undo()`.
- `SetDailyGoalIntent` répond sur ce qui vient de changer :

```swift
        // Un jour off, un objectif du jour de la semaine ou un bonus : celui
        // d'aujourd'hui peut rester différent.
        let set = manager.displayValue(for: manager.defaultTargetMl)
        let today = manager.displayValue(for: manager.targetMl)
        let dialog = set == today
            ? String(format: String(localized: "Daily goal set to %@.", comment: "Intent result; %@ is an amount"), set)
            : String(format: String(localized: "Daily goal set to %1$@. Today's goal stays at %2$@.",
                                    comment: "Intent result when today has its own goal; both are amounts"), set, today)
        return .result(dialog: "\(dialog)")
```

- `todaySummary` : pourcentage traité en Task 10.

- [ ] **Step 6: Chaînes**

```bash
cat > build/strings/t8.json <<'JSON'
[
 {"key":"Nothing was logged. Open HydroBar to see why.","comment":"Intent error: the drink was refused",
  "de":"Es wurde nichts eingetragen. Öffne HydroBar, um zu sehen, warum.","es":"No se registró nada. Abre HydroBar para saber por qué.",
  "fr":"Rien n'a été noté. Ouvrez HydroBar pour savoir pourquoi.","it":"Non è stato registrato nulla. Apri HydroBar per capire perché.",
  "ja":"何も記録されませんでした。HydroBar を開いて理由を確認してください。","nl":"Er is niets genoteerd. Open HydroBar om te zien waarom.",
  "pt":"Nada foi registrado. Abra o HydroBar para saber por quê.","zh-Hans":"未记录任何内容。打开 HydroBar 查看原因。"},
 {"key":"Removes the most recent drink logged today in HydroBar.","comment":"Undo Last Drink intent description",
  "de":"Entfernt das zuletzt heute in HydroBar eingetragene Getränk.","es":"Elimina la bebida más reciente registrada hoy en HydroBar.",
  "fr":"Retire la boisson la plus récente notée aujourd'hui dans HydroBar.","it":"Rimuove la bevanda più recente registrata oggi in HydroBar.",
  "ja":"今日 HydroBar に記録した最新の飲み物を削除します。","nl":"Verwijdert het laatste drankje dat vandaag in HydroBar is genoteerd.",
  "pt":"Remove a bebida mais recente registrada hoje no HydroBar.","zh-Hans":"移除今天在 HydroBar 中记录的最近一杯。"},
 {"key":"Daily goal set to %@.","comment":"Intent result; %@ is an amount",
  "de":"Tagesziel auf %@ gesetzt.","es":"Objetivo diario fijado en %@.","fr":"Objectif quotidien fixé à %@.","it":"Obiettivo giornaliero impostato a %@.",
  "ja":"1日の目標を %@ に設定しました。","nl":"Dagdoel ingesteld op %@.","pt":"Meta diária definida como %@.","zh-Hans":"每日目标已设为 %@。"},
 {"key":"Daily goal set to %1$@. Today's goal stays at %2$@.","comment":"Intent result when today has its own goal; both are amounts",
  "de":"Tagesziel auf %1$@ gesetzt. Das heutige Ziel bleibt bei %2$@.","es":"Objetivo diario fijado en %1$@. El de hoy sigue siendo %2$@.",
  "fr":"Objectif quotidien fixé à %1$@. Celui d'aujourd'hui reste à %2$@.","it":"Obiettivo giornaliero impostato a %1$@. Quello di oggi resta %2$@.",
  "ja":"1日の目標を %1$@ に設定しました。今日の目標は %2$@ のままです。","nl":"Dagdoel ingesteld op %1$@. Het doel van vandaag blijft %2$@.",
  "pt":"Meta diária definida como %1$@. A de hoje continua em %2$@.","zh-Hans":"每日目标已设为 %1$@。今天的目标仍为 %2$@。"}
]
JSON
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/t8.json
```

Retirer du catalogue l'ancienne description « Undoes the last change made in HydroBar. » si plus rien ne l'utilise.

- [ ] **Step 7: GREEN et commit**

Run: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Hors de l'app : dernière boisson vraiment retirée, réponses à jour, gourde suivante, Centre de contrôle rechargé

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 9: Bilan de la semaine et Concentration sur iPhone

Le bilan ne part que si le minuteur tourne au bon moment, donc jamais app suspendue. Et le filtre de Concentration promet « une pastille dans la barre de menu » sur un iPhone, où il coupe simplement les rappels.

**Files:**
- Create: `HydroBarShared/HydrationManager+WeeklySummary.swift`
- Modify: `HydroBarCore/HydrationStats.swift` ; `HydroBarShared/HydrationManager.swift`, `+Notifications.swift` ; `HydroBarIntents/HydroBarIntents.swift` ; `HydroBariOS/RemindersSettingsForm.swift`
- Test: `HydroBarTests/HydrationStatsTests.swift`

**Interfaces:**
- Consumes: `ActiveWindow.wallClock`, `DayMath.day` (Task 6), `ReminderTrigger.make` (Task 6)
- Produces: `HydrationStats.nextWeeklySummary(now:calendar:hour: (Date) -> Int) -> Date?`, `HydrationManager.scheduleWeeklySummary(now:)` (iOS)

- [ ] **Step 1: Tests rouges**

```swift
@Suite struct NextWeeklySummaryTests {
    private var paris: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        calendar.firstWeekday = 2
        return calendar
    }

    private func at(_ day: Int, _ hour: Int) -> Date {
        paris.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    /// Semaine qui commence le lundi : dimanche 20 septembre 2026.
    @Test func itFallsOnTheLastDayOfTheWeek() {
        #expect(HydrationStats.nextWeeklySummary(now: at(16, 10), calendar: paris, hour: { _ in 21 }) == at(20, 21))
        #expect(HydrationStats.nextWeeklySummary(now: at(20, 20), calendar: paris, hour: { _ in 21 }) == at(20, 21))
        #expect(HydrationStats.nextWeeklySummary(now: at(20, 21), calendar: paris, hour: { _ in 21 }) == at(27, 21))
    }

    /// Les heures d'un jour off sont celles du dimanche, pas d'aujourd'hui.
    @Test func itUsesTheHoursOfThatDay() {
        let hour: (Date) -> Int = { self.paris.component(.weekday, from: $0) == 1 ? 19 : 21 }
        #expect(HydrationStats.nextWeeklySummary(now: at(16, 10), calendar: paris, hour: hour) == at(20, 19))
    }
}
```

Expected: échec de compilation (`has no member 'nextWeeklySummary'`).

- [ ] **Step 2: Core**

```swift
    /// Prochain bilan : le dernier jour de la semaine de la locale, à l'heure
    /// que `hour` donne pour ce jour-là. Toujours postérieur à `now`.
    static func nextWeeklySummary(now: Date, calendar: Calendar, hour: (Date) -> Int) -> Date? {
        let lastWeekday = (calendar.firstWeekday + 5) % 7 + 1
        for offset in 0...7 {
            guard let day = DayMath.day(offset, after: now, calendar: calendar),
                  calendar.component(.weekday, from: day) == lastWeekday,
                  let date = ActiveWindow.wallClock(hour: hour(day), on: day, calendar: calendar),
                  date > now
            else { continue }
            return date
        }
        return nil
    }
```

- [ ] **Step 3: Manager**

Déplacer `sendWeeklySummaryIfDue()` dans `HydrationManager+WeeklySummary.swift` (rendre internes `lastWeeklySummaryWeek` et `todayForStats`), en extrayant le contenu :

```swift
extension HydrationManager {
    static let weeklySummaryID = "WEEKLY_SUMMARY"

    private func weeklySummaryContent(asOf today: HydrationStats.Today, includesStreak: Bool) -> UNMutableNotificationContent {
        let summary = HydrationStats.weekSummary(history: historyEntries, today: today)
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your week", comment: "Weekly summary notification title")
        var body = String(localized: "Goal reached \(summary.goalDays) days out of 7, \(displayValue(for: summary.averageMl)) a day on average.",
                          comment: "Weekly summary; first number is a day count, then an amount")
        if includesStreak, showStreak, currentStreak > 1 {
            body += " " + String(localized: "Current streak: \(currentStreak) days.",
                                 comment: "Weekly summary streak; the number is the streak length")
        }
        content.body = body
        content.sound = .default
        return content
    }

    #if os(iOS)
    /// iPhone : l'app dort à l'heure du bilan, il est donc programmé, et refait
    /// à chaque prise avec les chiffres du moment.
    func scheduleWeeklySummary(now: Date) {
        guard weeklySummaryEnabled else { return }
        let calendar = Calendar.current
        let hour: (Date) -> Int = { day in
            let rules = self.dayRules(on: day)
            return max(rules.endHour - 1, rules.startHour)
        }
        guard let date = HydrationStats.nextWeeklySummary(now: now, calendar: calendar, hour: hour) else { return }
        let isToday = calendar.isDate(date, inSameDayAs: now)
        // Les jours d'ici là comptent pour zéro tant que rien n'y est noté.
        let today = isToday ? todayForStats
            : HydrationStats.Today(date: date, amountMl: 0, targetMl: clampedGoal(plannedGoal(on: date)))
        let content = weeklySummaryContent(asOf: today, includesStreak: isToday)
        guard HydrationStats.total(lastDays: 7, history: historyEntries, today: today) > 0 else { return }
        let request = UNNotificationRequest(identifier: Self.weeklySummaryID, content: content,
                                            trigger: ReminderTrigger.make(at: date, now: now, calendar: calendar))
        UNUserNotificationCenter.current().add(request)
    }
    #endif
}
```

`sendWeeklySummaryIfDue()` garde ses conditions, utilise `weeklySummaryContent(asOf: todayForStats, includesStreak: true)` et n'est plus appelée par le minuteur que sous `#if os(macOS)`. Dans `scheduleNotifications()` : `#if os(iOS) scheduleWeeklySummary(now: now) #endif` après la boucle des rappels. `removePendingReminders()` ajoute `Self.weeklySummaryID` : sans objet sur Mac, où rien n'est en attente. `weeklySummaryEnabled` gagne `didSet { scheduleNotifications() }`.

Un bilan sans aucune prise sur sept jours ne part pas : personne n'a besoin d'une notification « 0 jour sur 7 ». `historyEntries` contient aussi le jour courant (`IntakeLog.dailyEntries`) : un bilan daté de dimanche compte donc bien les prises d'aujourd'hui.

- [ ] **Step 4: Filtre de Concentration**

```swift
struct HydroBarFocusFilter: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "HydroBar Reminders"
    #if os(iOS)
    static let description: IntentDescription? = IntentDescription("Silence HydroBar reminders during this Focus.")

    @Parameter(title: "Silence Reminders")
    var remindersAsBadge: Bool?
    #else
    static let description: IntentDescription? = IntentDescription("Show HydroBar reminders as a menu bar badge instead of notifications during this Focus.")

    @Parameter(title: "Reminders as a Badge")
    var remindersAsBadge: Bool?
    #endif
```

Le nom de la propriété ne change pas : il identifie le réglage déjà posé par l'utilisateur. Dans `displayRepresentation`, le titre actif est `"Reminders silenced"` sur iOS.

Comportement : pendant la Concentration, aucun rappel ni bilan ; à la fin, `setFocusFilterQuiet(false)` reprogramme tout ; un rappel manqué ne revient pas. `RemindersSettingsForm`, dernière section, sous l'interrupteur « Ne pas déranger » :

```swift
                    if manager.focusFilterQuiet {
                        Text("A Focus filter is silencing reminders.", comment: "Shown while the HydroBar Focus filter is active on iPhone")
                            .foregroundStyle(.secondary)
                    }
```

```bash
cat > build/strings/t9.json <<'JSON'
[
 {"key":"Silence HydroBar reminders during this Focus.","comment":"iPhone Focus filter description",
  "de":"HydroBar-Erinnerungen während dieses Fokus stummschalten.","es":"Silencia los recordatorios de HydroBar durante este modo de concentración.",
  "fr":"Coupe les rappels de HydroBar pendant cette concentration.","it":"Silenzia i promemoria di HydroBar durante questa full immersion.",
  "ja":"この集中モード中は HydroBar のリマインダーを止めます。","nl":"Zet HydroBar-herinneringen uit tijdens deze focus.",
  "pt":"Silencia os lembretes do HydroBar durante este foco.","zh-Hans":"在此专注模式期间静音 HydroBar 提醒。"},
 {"key":"Silence Reminders","comment":"iPhone Focus filter parameter",
  "de":"Erinnerungen stummschalten","es":"Silenciar recordatorios","fr":"Couper les rappels","it":"Silenzia promemoria",
  "ja":"リマインダーを止める","nl":"Herinneringen uitzetten","pt":"Silenciar lembretes","zh-Hans":"静音提醒"},
 {"key":"Reminders silenced","comment":"iPhone Focus filter summary",
  "de":"Erinnerungen stummgeschaltet","es":"Recordatorios silenciados","fr":"Rappels coupés","it":"Promemoria silenziati",
  "ja":"リマインダー停止中","nl":"Herinneringen uitgezet","pt":"Lembretes silenciados","zh-Hans":"提醒已静音"},
 {"key":"A Focus filter is silencing reminders.","comment":"Shown while the HydroBar Focus filter is active on iPhone",
  "de":"Ein Fokusfilter schaltet Erinnerungen stumm.","es":"Un filtro de concentración está silenciando los recordatorios.",
  "fr":"Un filtre de concentration coupe les rappels.","it":"Un filtro Full immersion sta silenziando i promemoria.",
  "ja":"集中モードフィルタによりリマインダーを停止しています。","nl":"Een focusfilter zet herinneringen uit.",
  "pt":"Um filtro de foco está silenciando os lembretes.","zh-Hans":"专注模式过滤器正在静音提醒。"}
]
JSON
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/t9.json
```

- [ ] **Step 5: GREEN et commit**

Run: VERT.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "iPhone : bilan de la semaine programmé, filtre de Concentration décrit tel qu'il est

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 10: Mac, accessibilité, typographie, pourcentages et entretien

**Files:**
- Create: `src/scripts/fix-french-spacing.py`
- Modify: `HydroBarCore/AppGroupStore.swift` et les sites de pourcentage ci-dessous
- Modify: `HydroBar/MainView.swift`, `HydroBarApp.swift`, `IntakeToast.swift`, `FocusModeMonitor.swift` ; `HydroBariOS/HydroBariOSApp.swift` ; `HydroBarShared/HydrationManager.swift` (`importBackup`, `updateCallDetector`) ; `HydroBarWidget/HydroBarWidget.swift`, `WidgetStreakLabel.swift`
- Modify: `src/HydroBar/.swiftlint.yml` et les fichiers signalés ; les quatre catalogues
- Test: `HydroBarTests/ProgressPercentTests.swift`, `HydroBarTests/FrenchSpacingTests.swift` (nouveaux)

**Interfaces:**
- Produces: `ProgressPercent.whole(_ ratio: Double) -> Int`

- [ ] **Step 1: Tests rouges**

```swift
import Foundation
import Testing
@testable import HydroBar

@Suite struct ProgressPercentTests {
    /// Tronqué : « 100 % » ne s'affiche qu'une fois l'objectif atteint.
    @Test(arguments: [(0, 0), (0.29, 29), (0.995, 99), (0.99999, 99), (1, 100), (1.256, 125), (-0.2, 0)] as [(Double, Int)])
    func theSamePercentEverywhere(_ ratio: Double, _ expected: Int) {
        #expect(ProgressPercent.whole(ratio) == expected)
    }

    @Test func aMissingGoalIsZero() {
        #expect(ProgressPercent.whole(.nan) == 0)
        #expect(ProgressPercent.whole(.infinity) == 0)
    }
}
```

```swift
import Foundation
import Testing

/// Aucun catalogue ne garde une espace ordinaire là où le français demande
/// une espace fine insécable.
@Suite struct FrenchSpacingTests {
    private static let catalogs = ["HydroBarShared/Localizable", "HydroBarWidget/Localizable",
                                   "HydroBarIntents/AppShortcuts", "HydroBariOS/InfoPlist"]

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
```

Expected: `cannot find 'ProgressPercent' in scope` ; une fois celui-ci écrit, `FrenchSpacingTests` échoue en listant les clés fautives.

- [ ] **Step 2: Pourcentages**

```swift
/// Le pourcentage affiché, le même partout : tronqué, pour ne pas annoncer
/// 100 % à un verre de l'objectif.
enum ProgressPercent {
    static func whole(_ ratio: Double) -> Int {
        guard ratio.isFinite, ratio > 0 else { return 0 }
        // 0,29 × 100 vaut 28,999… en virgule flottante.
        return Int(min(ratio * 100 + 1e-6, 9_999).rounded(.down))
    }
}
```

dans `AppGroupStore.swift` (compilé par le widget). L'appliquer à : `AccessoryWidgetViews.swift:20`, `HydroBarWidget.swift:94, 176, 270, 375`, `WaterRingView.swift:66`, `OnboardingView+iOS.swift:496`, `ProgressRingView.swift:44`, `HydroBarApp.swift:45, 352, 387`, `SettingsPreviews.swift:61`, `DeepLinkRouter.swift:228`, `HydrationManager.swift:1134`, `HydroBarIntents.swift:71`. L'anneau et la barre de menu gardent la forme compacte « 62% ». Dans les phrases et pour VoiceOver (`dayLabel` du widget, ligne 176), écrire selon la langue : `(Double(percent) / 100).formatted(.percent.precision(.fractionLength(0)))`. La clé « %lld%% » du widget n'a alors plus d'usage : la retirer.

- [ ] **Step 3: Espaces fines**

```python
#!/usr/bin/env python3
"""Pose les espaces fines insécables dans les valeurs françaises d'un catalogue.

Usage : python3 -I src/scripts/fix-french-spacing.py <catalogue.xcstrings>...
Idempotent. Ne remplace qu'une espace ordinaire déjà présente, donc ni une
heure ni une adresse, et jamais celle qui précède un format (« %@ », « %lld »).
"""
import json
import re
import sys

THIN = "\u202f"
BEFORE = re.compile(r"(?<=\S) (?=[;:?!»]|%%|%(?=$|[\s.,;:!?)»]))")
OPENING = re.compile(r"« ")


def fix(text):
    return OPENING.sub("«" + THIN, BEFORE.sub(THIN, text))


def walk(node):
    count = 0
    for key, item in node.items():
        if key == "value" and isinstance(item, str):
            fixed = fix(item)
            count += fixed != item
            node[key] = fixed
        elif isinstance(item, dict):
            count += walk(item)
    return count


for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as f:
        catalog = json.load(f)
    changed = sum(walk(e["localizations"]["fr"]) for e in catalog["strings"].values() if "fr" in e.get("localizations", {}))
    if changed:
        text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
        # Xcode écrit un objet vide sur trois lignes (avec une ligne vide).
        text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
    print(f"✓ {changed} valeur(s) dans {path}")
```

Le lancer sur les quatre catalogues, deux fois : le second passage doit dire 0 partout. Relire `git diff` : seules des valeurs `fr` changent. Une phrase App Shortcuts change aussi de texte : vérifier qu'aucune n'est touchée, sinon la laisser et l'exclure du test avec la raison. Retirer enfin la clé vide `""` et la clé morte « You're behind your pace for today. Time for a glass! », après `grep -rn "behind your pace" src/HydroBar --include='*.swift'`.

- [ ] **Step 4: Réinitialiser, avec confirmation dans le popover**

`MainContentView` : `@State private var isConfirmingReset = false`, et le pied :

```swift
            // Footer - Reset : la question se pose ici, jamais dans une fenêtre.
            Group {
                if isConfirmingReset {
                    HStack(spacing: 12) {
                        Text("Reset today's intake?", comment: "Confirmation before removing today's drinks")
                            .foregroundStyle(.secondary)
                        Button(String(localized: "Cancel", comment: "Cancel button")) { isConfirmingReset = false }
                            .keyboardShortcut(.cancelAction)
                        Button(String(localized: "Reset", comment: "Button: confirm removing today's drinks"), role: .destructive) {
                            isConfirmingReset = false
                            manager.resetDay()
                        }
                    }
                    .font(Theme.Font.caption)
                } else {
                    Button { isConfirmingReset = true } label: {
                        Label(String(localized: "Reset my day", comment: "Button to reset daily progress"), systemImage: "arrow.counterclockwise")
                            .font(Theme.Font.caption)
                            .foregroundColor(.gray)
                    }
                    .buttonStyle(.plain)
                    .disabled(manager.todayEvents.isEmpty)
                }
            }
            .padding(.vertical, 16)
```

`.onDisappear` remet aussi `isConfirmingReset = false`. Garder les commentaires de clé déjà présents dans le catalogue pour « Cancel » et « Reset today's intake? ». Échap annule la question ; vérifier au passage qu'il ne ferme pas le popover en même temps, sinon retirer le raccourci.

- [ ] **Step 5: VoiceOver**

- Boutons d'en-tête de `MainView` : `.accessibilityLabel(Text("Statistics", …))` et `.help(…)`, `.accessibilityAddTraits(currentView == .statistics ? .isSelected : [])` ; `.accessibilityLabel(Text("Settings", …))`. Reprendre les commentaires de clé existants.
- Widget Mac, ligne des sept jours : sortir `dayLabel(_:)` de l'extension iOS (hors `#if`) et le poser sur chaque case ; masquer la rangée des initiales (`.accessibilityHidden(true)`).
- `WidgetStreakLabel` : le symbole seul dit l'état. Ajouter :

```swift
    private var state: Text {
        if streak.paused { return Text("Paused", comment: "Widget streak state, VoiceOver") }
        return streak.todayRegular
            ? Text("Today counts", comment: "Widget streak state, VoiceOver: today already reached half of the goal")
            : Text("Today in progress", comment: "Widget streak state, VoiceOver: today has not reached half of the goal yet")
    }
```
et `.accessibilityValue(state)`.

```bash
cat > build/strings/t10-shared.json <<'JSON'
[{"key":"Reset","comment":"Button: confirm removing today's drinks","de":"Zurücksetzen","es":"Restablecer","fr":"Réinitialiser","it":"Reimposta","ja":"リセット","nl":"Resetten","pt":"Redefinir","zh-Hans":"重置"}]
JSON
cat > build/strings/t10-widget.json <<'JSON'
[{"key":"Paused","comment":"Widget streak state, VoiceOver","de":"Pausiert","es":"En pausa","fr":"En pause","it":"In pausa","ja":"一時停止中","nl":"Gepauzeerd","pt":"Em pausa","zh-Hans":"已暂停"},
 {"key":"Today counts","comment":"Widget streak state, VoiceOver: today already reached half of the goal","de":"Heute zählt","es":"Hoy cuenta","fr":"Aujourd'hui compte","it":"Oggi conta","ja":"今日は達成済み","nl":"Vandaag telt mee","pt":"Hoje conta","zh-Hans":"今天已计入"},
 {"key":"Today in progress","comment":"Widget streak state, VoiceOver: today has not reached half of the goal yet","de":"Heute läuft noch","es":"Hoy en curso","fr":"Aujourd'hui en cours","it":"Oggi in corso","ja":"今日は進行中","nl":"Vandaag nog bezig","pt":"Hoje em andamento","zh-Hans":"今天进行中"}]
JSON
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings/t10-shared.json
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarWidget/Localizable.xcstrings < build/strings/t10-widget.json
```

- [ ] **Step 6: Petites corrections sûres**

- `CallDetector.stop()` : ne plus appeler `onChange?(false)`, qui annonçait la fin d'un appel (« L'appel est fini, un verre ? ») quand on coupe simplement le réglage. La branche d'arrêt de `updateCallDetector()` lit `CallDetector.shared.isInCall` avant `stop()` (pas `isInCall`, déjà faux quand le réglage vient d'être coupé), puis appelle `scheduleNotifications()` si un appel était en cours et que `remindersActive` est vrai.
- `showContextMenu(for:)` : `menu.autoenablesItems = false` juste après `NSMenu()`, pour que les articles désactivés le restent. Vérifier que chaque article a l'état voulu.
- `showAbout()` : `NSApp.activate()` avant `runModal()`, comme les autres alertes.
- `IntakeToast` : `private var generation = 0`, incrémenté par chaque affichage ; `hide(animated:)` capture sa valeur et ne fait `orderOut` que si elle n'a pas changé. Une seconde prise pendant le fondu ne perd plus son message.
- `FocusModeMonitor` : `startMonitoring` n'appelle plus `startPeriodicCheck()` ; `setAutoSync(true)` l'appelle si `checkTimer == nil` ; `setAutoSync(false)` appelle `stopMonitoring()` avant `setFocusActive(false)`.
- `HydroBariOSApp` : `BackgroundRefresh.schedule()` passe en première ligne de la tâche de fond. Interrompue, elle ne se reprogrammait plus.
- `HydrationManager.importBackup` : `scheduleNotifications()` après `publishJournal()`.

- [ ] **Step 7: SwiftLint**

Ajouter `HydroBariOS`, `HydroBarBrand`, `HydroBarSync` à `included`. Attendu avant corrections : 9 avertissements, 0 erreur (relevé sur 9410256). Corriger ceux qui se règlent sans changer le comportement (longueur de ligne, ordre) ; laisser les longueurs de fichier et de type, non bloquantes.

- [ ] **Step 8: GREEN et commits**

Run: VERT. Deux commits, pour garder le diff des catalogues lisible.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/scripts/fix-french-spacing.py src/HydroBar/HydroBarTests/FrenchSpacingTests.swift '*.xcstrings' && git commit -m "Typographie française : espaces fines insécables dans tous les catalogues, clés mortes retirées

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "Mac : confirmation avant de réinitialiser, libellés VoiceOver, pourcentage unique, SwiftLint étendu

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 11: Recette § 18

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md` (nouveau § 18, après le § 17 et avant « Arguments de lancement de débogage »)

- [ ] **Step 1: Écrire le paragraphe**

```markdown
## 18. Corrections de l'audit (décembre 2026)

Ce qui ne se vérifie que sur appareil. Le reste est couvert par les tests. Exporter une sauvegarde
JSON sur chaque appareil avant de commencer.

**Données et iCloud**

1. Mise à jour par-dessus la version précédente, iPhone et Mac : même nombre de prises, mêmes
   totaux, même série qu'avant. Un Mac qui avait importé son historique v1 en double, dans le même
   fuseau, retrouve des journées justes ; `intakeLog.before-dedup.json` est à côté du journal.
2. Journal perdu : HydroBar fermé sur le Mac, renommer `intakeLog.json`, rouvrir. L'historique
   revient d'iCloud, sans journée doublée, et l'état passe de « Synchronisation » à « À jour ».
3. Santé activée sur l'iPhone, noter trois verres. Dans Xcode (Devices and Simulators), télécharger
   le conteneur de l'app, en retirer `intakeLog.json`, le remettre, rouvrir l'app : les trois verres
   restent dans Santé, une seule fois chacun, avant et après le retour des données d'iCloud.
4. iPhone redémarré et **pas** déverrouillé, puis une touche du widget de l'écran verrouillé ou une
   attente de quelques minutes : une fois déverrouillé, toutes les prises sont là.
5. Première synchro d'un long historique (plus de 300 prises) sur un compte iCloud vide : elle se
   termine, et un second appareil reçoit tout. C'est l'essai de la limite de 250 fiches par lot.
6. Mode avion, « Synchroniser maintenant » : la date de « À jour » ne bouge pas.
7. Horloge du Mac reculée de dix minutes à la main : changer l'objectif sur l'iPhone, attendre qu'il
   arrive, le changer sur le Mac. C'est la valeur du Mac qui reste sur les deux.
8. « Ce qui vous amène ici ? » → « Non précisé » sur un appareil : l'autre suit.
9. Réglages, Général, Langue et région, Calendrier : bouddhiste. L'objectif du jour, la série et les
   statistiques ne changent pas ; retour au grégorien, toujours rien.

**Rappels**

10. Changer le fuseau à la main (Réglages, Date et heure) : le prochain rappel tombe dans la plage
    active de la nouvelle heure, jamais la nuit.
11. iPhone, app fermée depuis la veille, dernier jour de la semaine, une heure avant la fin de la
    plage active : le bilan arrive, avec les chiffres du tableau de bord.
12. Filtre de Concentration de HydroBar sur iPhone : il s'appelle « Couper les rappels ».
    Concentration active : aucun rappel, et Réglages › Rappels le dit. Concentration finie : les
    rappels reprennent.

**Gestes**

13. « Maintenir pour ajouter » sur iPhone, puis, sans lever le doigt : Centre de contrôle, appel
    entrant, second doigt qui fait défiler. Le versement s'arrête à chaque fois, et ce qui a été
    versé est noté une seule fois. Un maintien d'une minute s'arrête à 2 litres.
14. « Dis Siri, annule la dernière boisson dans HydroBar », juste après avoir supprimé une prise à la
    main : une boisson part, aucune ne revient.
15. App fermée, deux touches du widget puis « combien ai-je bu dans HydroBar » : la réponse compte
    les deux verres, et l'anneau du widget ne recule pas.
16. Changer la première touche ou l'unité : le bouton du Centre de contrôle suit.
17. Mode gourde : « Gourde finie » depuis une notification, puis « Gourde à ½ » depuis la suivante :
    l'app montre la gourde 2 à moitié. Même chose à cheval sur l'iPhone et le Mac.
18. Raccourcis, « Définir l'objectif quotidien » un jour off qui a son propre objectif : la réponse
    donne le nouvel objectif, puis celui d'aujourd'hui.

**Mac**

19. « Réinitialiser ma journée » pose la question dans le popover ; Annuler, Échap et fermer le
    popover ne changent rien ; Réinitialiser se défait avec ⌘Z.
20. VoiceOver : « Statistiques », « Réglages », les sept jours du widget et l'état de la série sont lus.
21. Deux prises à moins d'une seconde : le second message s'affiche jusqu'au bout.
```

- [ ] **Step 2: Vérifier et committer**

Vérifier que chaque libellé cité existe dans le catalogue français, avec sa casse. `grep -n '^## ' docs/TESTFLIGHT_IOS.md` : § 18 entre § 17 et les arguments de lancement.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add docs/TESTFLIGHT_IOS.md && git commit -m "Recette § 18 : corrections de l'audit

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

### Task 12: Découper `HydrationManager.swift`, sans changement de comportement

Dernière tâche, seule dans ses commits : que des déplacements. Une correction trouvée en route se note, elle ne se glisse pas ici.

**Files:**
- Modify: `HydroBarShared/HydrationManager.swift`, `+Journal.swift`, `+WeeklySummary.swift`, `+Widget.swift`
- Create: `HydroBarShared/MenuBarIconStyle.swift`, `HydrationManager+Statistics.swift`, `HydrationManager+Hold.swift`, `HydrationManager+Actions.swift`, `HydrationManager+Lifecycle.swift`, `HydrationManager+Debug.swift`
- Modify: `src/HydroBar/.swiftlint.yml`

**Interfaces:** aucune signature ne change. Seul écart permis : `private` devient interne quand un membre est lu depuis un autre fichier.

| Fichier | Ce qui y va |
|---|---|
| `MenuBarIconStyle.swift` | l'enum en tête de fichier |
| `+Statistics.swift` | « Computed Properties for Statistics », « Allure », `getLast30DaysData`, `getLast7DaysHistoryData` |
| `+Hold.swift` | `beginHoldSession`, `addHeldWater`, `endHoldSession` |
| `+Actions.swift` | « Public Methods » : `addWater`, `addDrink`, `addPastDrink`, `removeEvent`, `importBackup`, `undo`, `canUndo`, `resetDay`, dernière prise |
| `+Lifecycle.swift` | `catchUp`, `setupTimers`, `rollOverIfNewDay`, `updateCallDetector`, `replanRemindersIfNeeded` |
| `+Widget.swift` | file du widget, observateur Darwin, persistance différée |
| `+Debug.swift` | données de démonstration, `testNotification` |

Restent dans la classe : toutes les propriétés stockées et `@AppStorage` (Swift l'impose), l'`init`, le `deinit`, l'objectif et le mode calme.

- [ ] **Step 1: Noter la référence**

TEST vert et COMPTE noté. `git show HEAD:src/HydroBar/HydroBarShared/HydrationManager.swift > build/manager-avant.swift`.

- [ ] **Step 2: Déplacer un fichier à la fois**

Pour chaque ligne du tableau : couper, coller dans `extension HydrationManager { … }` avec un en-tête d'une phrase, retirer `private` là où le compilateur le demande, TEST. Les commentaires voyagent avec leur code. Un `private(set)` reste dans la classe : si une extension doit écrire la propriété, le passer interne et l'écrire dans son commentaire.

- [ ] **Step 3: Prouver que rien n'a changé**

```bash
norm() { sed -E 's/^[[:space:]]+//; s/^(private(\(set\))? |fileprivate )//' "$@" | grep -vE '^(//.*|import .*|extension HydrationManager.*|\}|)$' | sort; }
diff <(norm build/manager-avant.swift <(git show HEAD:src/HydroBar/HydroBarShared/HydrationManager+Journal.swift) <(git show HEAD:src/HydroBar/HydroBarShared/HydrationManager+WeeklySummary.swift) <(git show HEAD:src/HydroBar/HydroBarShared/HydrationManager+Widget.swift)) \
     <(norm src/HydroBar/HydroBarShared/HydrationManager.swift src/HydroBar/HydroBarShared/MenuBarIconStyle.swift src/HydroBar/HydroBarShared/HydrationManager+{Statistics,Hold,Actions,Lifecycle,Debug,Journal,WeeklySummary,Widget}.swift)
```

À lancer **avant** de committer (`HEAD` est encore l'état de la Task 11). Expected: aucune différence, ou des lignes qu'on sait expliquer une par une (`@AppStorage(…) private var`, dont le `private` n'est pas en tête de ligne).

- [ ] **Step 4: Resserrer SwiftLint**

`wc -l` sur le plus long fichier du projet et relevé des avertissements, puis abaisser les seuils d'**erreur** `file_length` et `type_body_length` juste au-dessus du maximum restant (arrondi à la cinquantaine supérieure), et corriger le commentaire « HydrationManager : ~1 100 lignes aujourd'hui ». Cible du manager : moins de 600 lignes ; s'il reste au-dessus à cause des réglages stockés, l'écrire dans le commit plutôt que de forcer.

- [ ] **Step 5: GREEN et commit**

Run: VERT, même COMPTE qu'au Step 1.

```bash
test "$(git branch --show-current)" = "aedhx/ios-integration" && git add src/HydroBar && git commit -m "HydrationManager découpé en fichiers par rôle, sans changement de comportement

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
```

---

## Décisions qui appartiennent à Antoine

1. **La date de `paidEraEnd`.** Rien ne part en version gratuite sans elle.
2. **Plafond du maintien** : 2 000 ml proposés (dix secondes d'appui) ; l'audit disait 5 000. Une constante, `HoldToAdd.sessionLimitMl`.
3. **Deux totaux v1 différents pour un même jour** : les deux restent et s'additionnent. C'est juste pour deux Mac tenus séparément ou deux journées de voyage, trop pour une copie décalée ou plus ancienne ; ce double se voit et se supprime à la main. La première règle (« le plus grand gagne ») a été abandonnée après relecture : elle effaçait de vraies journées.
4. **Guillemets français** : le script y met aussi une espace fine (U+202F). La règle donnée ne citait que `; : ? ! %` ; retirer `»` et `OPENING` pour revenir en arrière.
5. **Pourcentage compact « 62% »** gardé dans l'anneau et la barre de menu, faute de place.
6. **Relire tout iCloud après un changement de format** (première moitié de N12) : non prévu ici. À décider avec le prochain changement de schéma.
7. **Champ `traits` dans CloudKit** : à déployer en Production avant la version publique (geste manuel, console CloudKit). Sans lui, les fiches de boissons perso avec traits seront refusées ; la Task 4 le montrera au lieu de le taire.

## Couverture du périmètre

| Demande | Task |
|---|---|
| Blocage de build, documentation | 1 |
| Journal perdu ou illisible, erreur de lecture, prise mal formée | 2 |
| Historique v1 doublé (import, fusion, journaux déjà migrés) | 3 |
| Refus d'iCloud, « À jour », tampons, « Non précisé », prise de widget d'un jour passé | 4 |
| Clés de jour | 5 |
| Rappels et changement d'heure (et défi sans minuit) | 6 |
| Maintien annulé, plafond, unité pendant la saisie | 7 |
| Dernière boisson, Centre de contrôle, intents à jour, recul du widget, gourde, « Définir l'objectif » | 8 |
| Bilan de la semaine, filtre de Concentration | 9 |
| Confirmation Mac, VoiceOver, typographie, pourcentages, SwiftLint, petits constats | 10 |
| Recette | 11 |
| Découpage du manager | 12 |
