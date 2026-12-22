# Rappels qui s'espacent et réglage par appareil : spécification et plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un rappel sans réponse en espace le suivant au lieu de le rapprocher, l'iPhone ne cite plus de quantités qui peuvent être fausses, et chaque appareil peut se taire sans faire taire les autres.

**Architecture:** la règle d'espacement est pure, dans `ReminderPlanner` : elle se déduit de la dernière prise, sans compteur à stocker ni app à réveiller. Le réglage par appareil est une clé locale, jamais synchronisée, qui entre dans `remindersActive`.

**Tech Stack:** Swift, UserNotifications, Swift Testing hébergé dans l'app Mac.

## La règle

Aujourd'hui : en retard, la cadence se resserre d'un tiers, et tant qu'on ne boit pas elle reste serrée. Quelqu'un qui est en réunion reçoit un rappel toutes les 20 minutes. Dans 1 706 avis lus, les rappels sont le deuxième reproche après le prix.

Avec « S'adapter à mon rythme » (allumé par défaut) :

| Rappels restés sans réponse depuis la dernière prise | Attente avant le suivant (intervalle 30 min) |
|---|---|
| 0 | 1 × (30 min) ; 20 min si, à ce moment-là, on sera en retard |
| 1 | 1,5 × (45 min) |
| 2 | 2 × (1 h) |
| 3 | 3 × (1 h 30) |
| 4 et plus | 4 × (2 h) |

- Une attente ne dépasse jamais 4 h, ni ne descend sous l'intervalle choisi si celui-ci est plus long.
- Une prise, sur n'importe quel appareil, un nouveau jour, ou la fin d'une pause remettent le compte à zéro.
- Les rappels ne s'arrêtent jamais tout seuls : une app qui se tait sans le dire paraît en panne.
- Éteint, l'intervalle est fixe.
- « Au réveil », « Avant de dormir » et « Dernier appel » ne changent pas.
- Le retard se juge à l'heure du rappel resserré, pas à l'heure du calcul : sinon, un recalcul à 10 h 50 croit que le rappel de 10 h 40 est passé et saute celui de 11 h.

Sur iPhone, un rappel est écrit des heures à l'avance et le widget peut noter un verre sans réveiller l'app : une quantité y devient fausse. Les textes d'iPhone n'en donnent plus. Le Mac, qui recalcule sans cesse, les garde.

## Global Constraints

- Mêmes contraintes que `docs/superpowers/plans/2026-12-22-cartes-feutrine-ecran-essentiel.md` (branche, commits, catalogues en 9 langues, limites SwiftLint, Core sans SwiftUI, `HydrationManager.swift` sous 600 lignes, ne jamais lancer l'app Mac Debug).
- Aucun texte culpabilisant, aucun « vous nous manquez ».
- `remindersOnThisDevice` n'entre jamais dans `SyncedSettings.registry`.

### Task 1: L'espacement

**Files:**
- Modify: `HydroBarCore/ReminderPlanner.swift`, `HydroBarShared/HydrationManager+Notifications.swift` (`reminderContext`), `HydroBar/RemindersSettingsPage.swift` et `HydroBariOS/RemindersSettingsForm.swift` (texte de l'interrupteur), `HydroBarShared/Localizable.xcstrings`
- Test: `HydroBarTests/ReminderPlannerTests.swift`, `ReminderScheduleTests.swift`, `ReminderProgramsTests.swift` si leurs dates changent

**Interfaces:**
- Produces: `ReminderPlanner.Context.spacesOut: Bool` ; `ReminderPlanner.gap(afterUnanswered:at:_:) -> TimeInterval` ; `ReminderPlanner.isBehindAtTightened(lastDrink:intervalMinutes:currentMl:targetMl:startHour:endHour:calendar:) -> Bool`

- [ ] **Step 1: Tests.** Remplacer les attentes qui supposaient une cadence constante et ajouter :

```swift
@Test func unansweredRemindersSpaceOut() {
    // 30, 45, 60, 90, puis 120 minutes.
    let dates = ReminderPlanner.upcoming(context(now: at(9), lastDrink: at(9), interval: 30), limit: 6)
    #expect(dates == [at(9, 30), at(10, 15), at(11, 15), at(12, 45), at(14, 45), at(16, 45)])
}

@Test func theCountIsReadFromTheLastDrinkNotFromNow() {
    // Recalculer à 11 h 30 donne la même suite, sans rien stocker.
    let dates = ReminderPlanner.upcoming(context(now: at(11, 30), lastDrink: at(9), interval: 30), limit: 2)
    #expect(dates == [at(12, 45), at(14, 45)])
}

@Test func aDrinkStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(13), lastDrink: at(13), interval: 30), limit: 2)
    #expect(dates == [at(13, 30), at(14, 15)])
}

@Test func onlyTheFirstReminderComesSoonerWhenBehind() {
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10), behind: true), limit: 2)
    #expect(dates == [at(10, 40), at(12, 10)])
}

@Test func aNewDayStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(20), lastDrink: at(17), interval: 60), limit: 4)
    // 18 h, 19 h 30, 21 h 30, puis le lendemain 8 h et 9 h 30.
    #expect(dates == [at(21, 30), at(day: 16, 8), at(day: 16, 9, 30), at(day: 16, 11, 30)])
}

@Test func theEndOfASnoozeStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(12), lastDrink: at(9), interval: 60, notBefore: at(13, 30)), limit: 2)
    #expect(dates == [at(13, 30), at(15)])
}

@Test func aGapNeverExceedsFourHours() {
    let dates = ReminderPlanner.upcoming(context(now: at(8), lastDrink: at(8), interval: 120), limit: 3)
    #expect(dates == [at(10), at(13), at(17)])
}

@Test func aLongChosenIntervalIsNeverShortened() {
    let dates = ReminderPlanner.upcoming(context(now: at(8), lastDrink: at(8), interval: 300), limit: 2)
    #expect(dates == [at(13), at(18)])
}

@Test func withoutAdaptingTheIntervalStaysFixed() {
    var fixed = context(now: at(10), lastDrink: at(10))
    fixed.spacesOut = false
    #expect(ReminderPlanner.upcoming(fixed, limit: 3) == [at(11), at(12), at(13)])
}

@Test func aDrinkFromLongAgoGivesTheSameDatesAllDay() {
    // Trois jours sans rien : la suite d'aujourd'hui part du début de la journée,
    // pas d'un point qui glisse avec l'heure.
    let morning = ReminderPlanner.upcoming(context(now: at(7), lastDrink: at(day: 12, 10)), limit: 3)
    let noon = ReminderPlanner.upcoming(context(now: at(9), lastDrink: at(day: 12, 10)), limit: 2)
    #expect(morning == [at(8), at(9, 30), at(11, 30)])
    #expect(noon == [at(9, 30), at(11, 30)])
}
```

  Et pour le retard jugé à l'heure du rappel : objectif 2 000 ml, 8 h – 22 h, dernière prise à 10 h, intervalle 60. Choisir une quantité pour laquelle on n'est pas en retard à 10 h mais on l'est à 10 h 40 → `isBehindAtTightened` vrai ; une quantité au-dessus de l'allure de 10 h 40 → faux.

- [ ] **Step 2: Les voir échouer.** `suite ReminderPlannerTests` (tests hors suite : vérifier avec `compte` qu'ils ont tourné, sinon `vert`).

- [ ] **Step 3: Implémenter.** Dans `Context`, ajouter `var spacesOut = true` et préciser que `behindPace` est « en retard à l'heure du rappel resserré ». Remplacer le calcul :

```swift
    /// Attente après `count` rappels restés sans réponse, en multiples de l'intervalle.
    static let spacing: [Double] = [1, 1.5, 2, 3, 4]
    static let maximumGap: TimeInterval = 4 * 3_600

    static func upcoming(_ context: Context, limit: Int = 6) -> [Date] {
        var result: [Date] = []
        var (candidate, unanswered) = first(context)
        for _ in 0..<1_000 {
            if result.count >= limit || candidate == never { break }
            if candidate > context.now { result.append(candidate) }
            // Le rappel de `candidate` est à son tour resté sans réponse.
            (candidate, unanswered) = next(after: candidate, unanswered: unanswered + 1, context)
        }
        return result
    }

    /// Le rappel suivant, et le nombre de rappels sans réponse avant lui : un
    /// nouveau jour ou la fin d'une pause remettent le compte à zéro.
    private static func next(after date: Date, unanswered: Int, _ context: Context) -> (Date, Int) {
        let raw = date.addingTimeInterval(gap(afterUnanswered: unanswered, at: date, context))
        let placed = place(raw, context)
        let isFresh = !context.calendar.isDate(placed, inSameDayAs: date)
            || context.notBefore.map { raw < $0 } ?? false
        return (placed, isFresh ? 0 : unanswered)
    }

    static func gap(afterUnanswered count: Int, at date: Date, _ context: Context) -> TimeInterval {
        let base = TimeInterval(max(context.rules(on: date).intervalMinutes, 1) * 60)
        if count == 0, context.behindPace, context.calendar.isDate(date, inSameDayAs: context.now) {
            return max(base * 2 / 3, TimeInterval(minimumAdaptiveIntervalMinutes * 60))
        }
        guard context.spacesOut else { return base }
        return max(base, min(base * spacing[min(count, spacing.count - 1)], maximumGap))
    }
```

  `first` renvoie `next(after: anchor, unanswered: 0, context)`, avec `anchor` = la dernière prise si elle date d'aujourd'hui ou de moins de 24 h, sinon le début de la journée de `now`. Chercher les autres appelants de `interval(at:)` et les passer sur `gap`. Le minuteur du Mac recalcule souvent : la suite ne doit dépendre que de la dernière prise.

  Dans `reminderContext`, `behindPace: adaptiveReminders && ReminderPlanner.isBehindAtTightened(…)` et `spacesOut: adaptiveReminders`. Utiliser les règles du jour (heures actives des jours off).

- [ ] **Step 4: Texte de l'interrupteur**, Mac et iPhone (clé nouvelle, l'ancienne retirée si plus personne ne l'emploie) : « Reminders stop once your goal is reached, come a bit sooner when you're behind, and space out when you don't respond. » / « Les rappels s'arrêtent une fois l'objectif atteint, viennent un peu plus tôt si vous êtes en retard, et s'espacent quand vous n'y répondez pas. »

- [ ] **Step 5: `vert`, puis commit** : « Rappels : ils s'espacent quand on n'y répond pas ».

### Task 2: Des textes toujours vrais sur iPhone

**Files:**
- Modify: `HydroBarCore/ReminderContent.swift`, `HydroBarCore/ReminderSchedule.swift`, `HydroBarShared/HydrationManager+Notifications.swift`, `HydroBarShared/Localizable.xcstrings`
- Test: `ReminderContentTests.swift`, `ReminderScheduleTests.swift`

**Interfaces:**
- Produces: `ReminderSchedule.Input.showsAmounts: Bool` (vrai par défaut) ; `ReminderContent.plainBody(index: Int) -> String`

- [ ] **Step 1: Tests** : avec `showsAmounts = false`, aucun corps de rappel ordinaire ne contient de chiffre, dans les 9 langues ; deux rappels qui se suivent n'ont pas le même texte ; le retard garde son son ; avec `showsAmounts = true`, rien ne change.
- [ ] **Step 2: Les voir échouer.**
- [ ] **Step 3: Implémenter.** Trois textes à tour de rôle selon l'index : « A glass of water? » / « Un verre d'eau ? » ; « Time to hydrate! » (clé existante) ; « A few sips, whenever suits you. » / « Quelques gorgées, quand vous voulez. ». Dans `scheduleNotifications`, `showsAmounts` est faux sur iOS. Rappels d'un autre jour : même rotation sur iPhone.
- [ ] **Step 4: `vert`, puis commit** : « Rappels iPhone : plus de quantités écrites d'avance ».

### Task 3: Un réglage par appareil

**Files:**
- Modify: `HydroBarCore/DeviceOnlyKeys.swift`, `HydroBarShared/ReminderDeviceState.swift`, `HydroBarShared/HydrationManager+Notifications.swift`, `HydroBar/RemindersSettingsPage.swift`, `HydroBariOS/RemindersSettingsForm.swift`, `HydroBarShared/Localizable.xcstrings`, `docs/TESTFLIGHT_IOS.md`
- Test: `ReminderDeviceStateTests.swift`, le test qui vérifie que `DeviceOnlyKeys.all` n'est pas synchronisé

**Interfaces:**
- Produces: `DeviceOnlyKeys.remindersOnThisDevice` ; `ReminderPermissionHost.remindersOnThisDevice: Bool { get set }` ; `ReminderPermissionHost.remindersAllowed: Bool` (réglés et permis par le système) ; `remindersActive` = `remindersAllowed && remindersOnThisDevice`

- [ ] **Step 1: Tests** : allumé par défaut (clé absente) ; éteint, `remindersActive` est faux et `notificationsEnabled` n'a pas bougé ; l'éteindre appelle `reminderAuthorizationDidChange` (les rappels en attente et le bilan partent) ; allumer les rappels depuis cet appareil (`remindersRequestAnswered(granted: true)`) le rallume ; la clé est dans `DeviceOnlyKeys.all`.
- [ ] **Step 2: Les voir échouer.**
- [ ] **Step 3: Implémenter.** Propriété calculée sur `UserDefaults.standard` dans l'extension du manager, `objectWillChange.send()` avant l'écriture, comme `remindersSnoozedUntil` ; rien dans `HydrationManager.swift`.
  Réglages : l'interrupteur principal lit `remindersAllowed`. Juste dessous, quand la synchro est allumée ou que l'appareil est éteint : « On this iPhone » / « Sur cet iPhone » (« On this Mac » / « Sur ce Mac »), avec dessous « Turns off reminders and the weekly summary here only. Your other devices keep theirs. » / « Coupe les rappels et le bilan de la semaine ici seulement. Vos autres appareils gardent les leurs. » iPad compris : « Sur cet appareil » si l'idiome n'est pas `.phone`. Le reste de la page suit `remindersActive`, comme aujourd'hui. Relire chaque emploi de `remindersActive` et dire dans le rapport pourquoi il est juste.
- [ ] **Step 4: Recette § 20** dans `docs/TESTFLIGHT_IOS.md`, courte et en français : couper le Mac et vérifier que l'iPhone sonne encore ; ignorer trois rappels et regarder l'écart grandir ; noter un verre depuis le widget et lire le rappel suivant.
- [ ] **Step 5: `vert`, puis commit** : « Rappels : chaque appareil peut se taire seul ».
