# HydroBar : Santé, objectif adaptatif, programmes et défis calmes (sous-projet 4)

Date : 14 décembre 2026. Branche : `aedhx/ios-sante`, partie de `aedhx/ios-dashboard` à `2912b86`. Les sous-projets 1 à 3 attendent leur recette sur appareil. Ordre de fusion prévu : `ios-site-identity`, `ios-gamification` (puis `ios-onboarding-why`), `ios-sync-boissons`, `ios-dashboard`, puis cette branche, rebasée à chaque étape.

## 1. Pourquoi

L'iPhone est le compagnon qui va partout. Ce sous-projet le relie à ce qu'il sait du corps et du jour :
- **Apple Santé** reçoit l'eau bue ;
- le **sport** et la **chaleur** proposent un objectif du jour plus haut ;
- deux **programmes** encadrent la journée, et un troisième suit le sport ;
- des **défis calmes** d'une semaine aident à installer une habitude.

Tout reste fidèle à la ligne de la gamification : rien n'est imposé, rien ne pousse à boire le soir pour rattraper, ni points, ni classement, ni échec affiché.

## 2. Décisions (validées par Antoine le 14 décembre)

| Sujet | Décision |
|---|---|
| Périmètre | Santé, programmes, objectif adaptatif et défis calmes, tous dans ce sous-projet. La série avec gels est déjà dans `ios-gamification`. |
| Santé | **Écrire seulement.** Chaque prise devient un échantillon « Eau » avec sa **part comptée**. Les prises arrivées du Mac par la synchro sont écrites aussi. Une prise supprimée est retirée de Santé ; une prise restaurée y revient. HydroBar ne lit pas l'eau des autres apps. Il lit les **entraînements**. |
| Bonus : sources | **Activité et chaleur.** Sport : environ 50 cl par heure, à partir de 20 min. Marche et randonnée : environ 25 cl par heure, à partir de 45 min. Chaleur : +25 cl à partir de 28 °C, +50 cl à partir de 32 °C. Plafond : +1 L par jour, toutes sources confondues. La météo vient de WeatherKit, avec une localisation approximative demandée seulement à l'activation de la chaleur. |
| Bonus : application | **Proposé, appliqué d'un geste.** Une plaque calme sur Aujourd'hui, et une notification après le sport : « Séance de 45 min · +40 cl aujourd'hui ? », avec « Ajouter » et « Non merci ». Rien ne change sans geste. L'objectif du jour ainsi modifié se synchronise avec le Mac. |
| Programmes | « Au réveil » et « Avant de dormir » existent sur iPhone et Mac. Leurs réglages sont synchronisés et ils sonnent comme les rappels actuels. « Après le sport » est sur iPhone seulement. Tous sont **éteints par défaut** et gratuits. |
| Défis | **Un défi à la fois**, d'une semaine, choisi dans un catalogue de 6. Une carte à 7 pastilles apparaît sur Aujourd'hui (iPhone) et dans le popover (Mac). Le bilan est doux, aucun échec n'est affiché, l'abandon est libre. L'état est synchronisé. |
| Validation | Construction en autonomie ; Antoine fait la recette à la fin. |

## 3. Apple Santé (iPhone)

### 3.1 Activation

- Réglages › **Santé** (nouvelle section iPhone) contient l'interrupteur « Écrire l'eau dans Santé », **éteint par défaut**. L'activer demande l'autorisation : écriture `dietaryWater`, lecture `workoutType`. Un refus laisse l'interrupteur éteint et affiche une ligne d'aide qui pointe vers l'app Santé.
- **Date d'activation.** Seules les prises datées après l'activation sont écrites. Les rattraper toutes doublerait l'historique de quelqu'un qui a déjà noté son eau ailleurs.
- L'état « Santé activée » et la date d'activation sont **locaux à l'appareil**. Ils ne sont jamais synchronisés : le Mac n'a pas Santé.

### 3.2 Échantillons

- Un échantillon par prise non supprimée, avec :
  - `HKQuantityType(.dietaryWater)` en millilitres, valeur `hydratedMl` (la part comptée) ;
  - `start` = `end` = la date de la prise ;
  - les métadonnées `HKMetadataKeySyncIdentifier` = l'UUID de la prise, `HKMetadataKeySyncVersion` = la version de la prise (§ 3.3), et `HKMetadataKeyFoodType` = le nom affiché de la boisson.
- Une prise dont la part comptée vaut 0 n'est pas écrite.

### 3.3 Réconciliation (pas de suivi événement par événement)

Un `HealthWriter` (dans `HydroBariOS/`, seul endroit qui importe HealthKit) compare deux ensembles :
- **le voulu** : les prises non supprimées depuis la date d'activation, chacune avec sa version ;
- **l'écrit** : un registre local `healthWritten`, qui associe un UUID à une version.

Il en déduit trois listes, calculées par une fonction pure du Core, `HealthReconciler.diff(wanted:written:)` :
- **à écrire** : les prises absentes du registre, ou présentes avec une version plus ancienne. Grâce à l'identifiant de synchronisation, Santé remplace alors l'ancien échantillon au lieu d'en créer un second ;
- **à supprimer** : les UUID du registre qui ne sont plus voulus (prise supprimée, ou synchro qui a apporté une pierre tombale). La suppression passe par un prédicat sur `HKMetadataKeySyncIdentifier` ;
- **inchangées**.

**Version d'une prise.** C'est `1 + restoredAt` (en secondes ; 1 si la prise n'a jamais été restaurée). Santé ne remplace un échantillon de même identifiant de synchro que par une version plus grande : seule une restauration, qui date `restoredAt`, fait donc réécrire une prise. Une prise modifiée sans restauration (quantité, date, boisson) garde sa version et n'est pas réécrite ; le journal ne modifie pas une prise sur place.

**Décisions de réalisation.** Le registre survit à un arrêt puis une remise en marche ; la date d'activation, elle, repart à chaque activation, et les prises enregistrées interrupteur éteint ne sont jamais ajoutées. Le voulu est donc « depuis l'activation » ∪ « présent dans le registre » : supprimer une prise écrite avant une pause retire bien son échantillon. **Limite acceptée** : restaurer une prise d'avant l'activation qui n'est plus dans le registre ne la réécrit pas. « Retirer » attend la fin du passage en cours.

**Quand la réconciliation tourne :**
- au lancement ;
- au retour au premier plan ;
- après chaque changement du journal (ajout, suppression, annulation, réception de la synchro), avec un délai de 2 s pour regrouper ;
- à l'actualisation en arrière-plan existante.

**Fonctionnement :**
- Elle travaille par lots de 100 au plus.
- Le registre n'est mis à jour qu'après le succès de chaque écriture ou suppression. Un échec est simplement retenté au passage suivant.

**Arrêt :**
- Désactiver Santé **ne supprime rien** dans Santé. Le registre est gardé pour une réactivation.
- Un lien « Retirer les données HydroBar de Santé » propose de tout supprimer, avec une confirmation.

### 3.4 Entraînements

- Une `HKObserverQuery` porte sur `HKWorkoutType`, avec `enableBackgroundDelivery(.immediate)`, ce qui demande l'entitlement de livraison en arrière-plan. Une `HKAnchoredObjectQuery` lit ensuite les nouvelles séances. L'ancre est mémorisée sur l'appareil.
- Seules les séances **terminées aujourd'hui** comptent. Leur durée et leur type alimentent le bonus Sport (§ 4).
- Les entraînements sont lus **seulement** si le bonus Sport ou le programme « Après le sport » est actif. Les deux demandent la lecture des entraînements au moment où on les active, même si l'écriture de l'eau est éteinte.
- **Aucune donnée de Santé ne part dans iCloud** : ni séance, ni durée, ni bonus calculé (règle App Store 5.1.3). Seul l'objectif du jour accepté d'un geste se synchronise.

## 4. Objectif adaptatif

### 4.1 Calcul (Core, pur)

`GoalBonus.compute(workouts:temperatureMaxC:settings:)` renvoie une liste de `GoalBonus.Item`. Chaque item contient sa source (`.workout(id, kind, minutes)` ou `.heat(celsius)`), son montant en ml et un texte clé.

**Sport**
- Types « marche » : `walking` et `hiking`. Seuil de 45 min, 250 ml par heure.
- Tous les autres types : seuil de 20 min, 500 ml par heure.
- Le montant d'une séance est arrondi aux 50 ml les plus proches.

**Chaleur**
- 28 °C ou plus : +250 ml. 32 °C ou plus : +500 ml.
- La température utilisée est la **maximale du jour** prévue.

**Plafond**
- La somme de tous les bonus du jour, acceptés et proposés, ne dépasse jamais **1 000 ml**.
- Un item qui ferait dépasser le plafond est réduit, ou retiré s'il tombe à 0.

**Idempotence**
- Un même entraînement (identifiant Santé) ou la chaleur d'un même jour ne donne qu'**un** item.
- Un item déjà accepté ou refusé ne revient pas.

### 4.2 Proposition

- **Plaque sur Aujourd'hui (iPhone).** Elle a le style des plaques du site : icône, texte, « Ajouter » et « Non merci ». Elle montre un item à la fois, le plus ancien d'abord. Exemples :
  - « Séance de 45 min · +40 cl aujourd'hui ? »
  - « Il fera 31 °C · +25 cl aujourd'hui ? »
- **Notification après le sport** : voir le programme « Après le sport », § 5.3.
- **Ajouter** applique le bonus (§ 4.3). **Non merci** l'écarte pour la journée.
- L'état accepté ou écarté de chaque item est local et dure la journée, avec la clé (jour, source).

**Garde-fous**
- **Pas en fin de journée** : aucune proposition (plaque ou notification) dans les 2 dernières heures des heures actives, ni après leur fin. Un item arrivé tard est écarté en silence. On ne pousse jamais à rattraper le soir.
- **Profil médical** : si la raison d'utilisation est « médical », le bonus n'est **ni calculé ni proposé**, et les réglages Sport et Chaleur sont masqués et remplacés par « Suivez l'objectif de votre médecin ». Cette raison vient de la branche `ios-onboarding-why` : clé UserDefaults `usageReason`, valeur brute `"medical"`. Ce sous-projet lit la clé brute de façon défensive (`UsageReasonGate.isMedical(defaults:)`, dans le Core), pour que tout marche avant et après la fusion.
- **Lecture seule** : aucune proposition.

### 4.3 Application

**Bonus du jour.** Un nouveau réglage **synchronisé**, `goalBonus`, de type chaîne JSON `{"day":"yyyy-MM-dd","ml":Double}`, porte le cumul accepté du jour.
- L'objectif du jour devient `plannedGoal(aujourd'hui) + bonus`, si `day` est aujourd'hui.
- Le bonus s'éteint de lui-même le lendemain : une clé d'un autre jour est ignorée.
- Accepter un item ajoute son montant, toujours dans la limite du plafond, puis note l'objectif du jour dans le journal (`setTodayGoal`) pour que la journée soit jugée contre lui.
- Le Mac reçoit le réglage par la synchro et affiche le même objectif. Il ne sait pas d'où vient le bonus : c'est voulu, la donnée de Santé ne quitte pas l'iPhone.

**Affichage.** Sous l'anneau, une mention discrète « dont +40 cl aujourd'hui », avec un bouton « Retirer ». Retirer remet le bonus à 0 et ne repropose rien ce jour-là, sur tous les appareils : un marqueur `closed` voyage dans le JSON synchronisé de `goalBonus`. Une garde unique du Core (`GoalBonus.isOpen`) sert la plaque, « Ajouter » et « Non merci » de la notification ; une notification d'un autre jour ne fait rien, et la plaque revérifie l'heure limite à l'acceptation.

**Réglages › Objectif adaptatif** (iPhone)
- Deux interrupteurs, « Sport » et « Chaleur », **éteints par défaut**.
- Activer Sport demande la lecture des entraînements. Activer Chaleur demande la localisation « Quand l'app est active », en précision réduite.
- Les montants et seuils ne sont pas réglables en v1.

### 4.4 Météo (WeatherKit)

- La température maximale du jour est demandée **une fois par jour** : au premier lancement ou retour au premier plan après le début des heures actives, ou par l'actualisation en arrière-plan. Elle est gardée en cache local pour la journée.
- La position approximative (`CLLocationManager`, `.reducedAccuracy`) est lue au moment de la requête. Elle n'est **jamais stockée**, seule la température l'est, et jamais synchronisée.
- Une erreur (pas de réseau, pas d'autorisation, WeatherKit indisponible) supprime simplement le bonus Chaleur pour ce jour, sans message.
- **Attribution obligatoire.** La plaque Chaleur et le réglage Chaleur affichent la marque « Météo » d'Apple (`WeatherService.attribution`, marque combinée et lien légal), comme Apple l'exige.
- **Builds non signés.** `HBWeatherKitEnabled = $(CODE_SIGNING_ALLOWED)` dans l'Info.plist iPhone, comme pour CloudKit. Sans entitlement, aucun appel n'est fait.
- **HealthKit.** Sans entitlement, la demande d'autorisation échoue proprement : l'interrupteur reste éteint et un message s'affiche. On ajoute aussi `HBHealthKitEnabled` pour ne rien tenter dans les builds non signés.

## 5. Programmes

**Réglages › Programmes**, sur iPhone et Mac, regroupe trois programmes, **éteints par défaut**.

### 5.1 Au réveil (iPhone et Mac, réglage synchronisé)

- Un rappel au **début des heures actives du jour** : « Un verre d'eau pour commencer la journée », avec les touches rapides en actions, comme les rappels actuels.
- Il n'est pas planifié pour un jour où une prise existe déjà avant cette heure, ni un jour de repos ou de pause si le planificateur de jours le désactive.
- Il **s'ajoute** au planning des rappels existant, au même titre que les rappels ordinaires. Il respecte l'interrupteur global des rappels : rappels coupés, programme silencieux.
- Clé synchronisée : `programWake` (bool).

### 5.2 Avant de dormir (iPhone et Mac, réglage synchronisé)

- Un rappel « Un dernier verre avant de dormir », **N minutes avant la fin des heures actives**. N vaut 30, 45 ou 60 ; 45 par défaut.
- Il **remplace** le dernier rappel ordinaire s'il tombe dans les 60 min avant lui. Il n'est jamais planifié si l'objectif du jour est atteint au moment de la planification. Son texte ne demande jamais une quantité : un verre, pas un rattrapage.
- Clés synchronisées : `programBedtime` (bool) et `programBedtimeLeadMinutes` (int).

### 5.3 Après le sport (iPhone seulement, réglage local)

- Quand une séance éligible (§ 4.1) se termine, une notification arrive : « Belle séance de 45 min · bois 40 cl ». Si le bonus Sport est actif, elle porte les actions « Ajouter 40 cl à l'objectif du jour » et « Non merci ». Elle porte toujours les touches rapides (les repères de la gourde en mode gourde).
- Elle n'est envoyée ni pendant les 2 dernières heures actives, ni en dehors des heures actives, ni pour le profil médical s'il s'agit du bonus. Le rappel « bois » reste envoyé : c'est un verre, pas un objectif.
- Une même séance ne donne qu'une notification, grâce au registre local des identifiants vus.
- La livraison en arrière-plan n'est pas garantie par iOS. Le texte ne dit jamais « tout de suite ».
- Clé locale : `programWorkout` (bool).

Ces programmes sont intégrés au planificateur de rappels (`ReminderPlanner`, pur) avec des tests. Les rappels des programmes sont **des rappels** : ils obéissent au silence en appel, au mode Concentration et au snooze, comme les autres.

## 6. Défis calmes

### 6.1 Catalogue (Core)

Six défis d'une semaine, chacun réussi **5 jours sur 7** :

| Id | Nom | Jour validé si… |
|---|---|---|
| `wakeGlass` | Un verre au réveil | une prise dans l'heure qui suit le début des heures actives |
| `waterFirst` | De l'eau d'abord | la première prise du jour est de l'eau (ou de l'eau gazeuse) |
| `spread` | Répartir sur la journée | au moins une prise dans chacun des trois tiers des heures actives |
| `noEveningCatchUp` | Pas de rattrapage du soir | moins de 40 % du volume compté du jour après 18 h, avec au moins une prise dans la journée |
| `lessAfternoonCoffee` | Moins de café l'après-midi | aucune prise de café, thé ou autre boisson caféinée après 14 h, avec au moins une prise dans la journée |
| `regularDays` | 5 jours réguliers | au moins 50 % de l'objectif du jour |

**Boissons caféinées.** Les boissons du catalogue intégré `coffee` et `tea`. Les boissons perso ne sont pas classées en v1.

**Règle des 50 %.** Elle duplique `StreakEngine.regularFraction` de la branche gamification. À la fusion, `regularDays` lira cette constante ; d'ici là, une constante locale vaut 0,5, avec un commentaire qui le signale.

**Évaluation.** `Challenge.evaluate(log:start:now:activeHours:calendar:)` est une fonction pure. Elle renvoie 7 états de jour :
- `done` : validé ;
- `open` : aujourd'hui, pas encore validé ;
- `future` : à venir ;
- `missed` : jour passé non validé. Il est **affiché comme neutre**, jamais en rouge ni barré.

### 6.2 Cycle de vie

- **Choisir.** Depuis Réglages › Défis, ou depuis la carte vide « Choisir un défi », qui n'apparaît que si l'utilisateur l'a demandée (§ 6.3). Le défi commence **aujourd'hui** et dure 7 jours calendaires.
  *Note de recette (15 décembre) :* si le jour ne peut plus être réussi au moment du lancement, le défi commence **demain** (`Challenge.startDay`, Core) et s'affiche « Commence demain » d'ici là (phase `scheduled`). Défi par défi : `wakeGlass` après la première heure active ; `waterFirst` si la première prise du jour n'est pas de l'eau ; `spread` si un tiers terminé est resté sans prise ; `noEveningCatchUp` après 18 h si la part du soir atteint déjà 40 % (ou sans aucune prise) ; `lessAfternoonCoffee` après un café ou un thé bu après 14 h ; `regularDays` jamais (la moitié de l'objectif reste possible jusqu'à minuit). Un jour déjà validé compte toujours.
- **Fin.** Après le 7e jour, la carte affiche un bilan doux pendant la journée suivante :
  - à 5 jours ou plus : « Défi réussi · 6 jours sur 7 » ;
  - en dessous : « 4 jours sur 7 · une autre semaine ? ». Jamais « échec ».
  On peut alors le refaire, en choisir un autre, ou fermer.
- **Abandon.** Libre à tout moment, avec une confirmation légère. Rien n'est gardé de l'essai abandonné.
- **Historique.** Les défis réussis sont gardés dans un petit historique synchronisé, limité aux 20 derniers. Réglages › Défis affiche « Réussi 2 fois » à côté de chaque défi. Pas de badge, pas de récompense.
- **Synchronisation.** Les réglages synchronisés `challengeActive` (chaîne JSON `{"id":…, "start":"yyyy-MM-dd"}` ou vide) et `challengeHistory` (chaîne JSON, tableau de `{"id","end","days"}`). Dernier écrit gagne, comme les autres réglages.

### 6.3 Interface

- **iPhone, Aujourd'hui.** Une carte discrète sous les touches rapides, sur une vitre : nom du défi et 7 pastilles. Les états `done`, `open`, `future` et `missed` se distinguent par le remplissage et le contour, jamais par du rouge. Toucher la carte ouvre le détail : la règle du défi, les jours, « Abandonner ».
  *Note de recette (15 décembre) :* la carte, cachée sous le journal, devient une **pastille compacte juste sous la légende de l'anneau** : petit anneau des jours validés sur 7 (vert au bilan réussi), nom, « Jour 3 sur 7 », « Commence demain » ou le bilan, chevron ; nom et état passent sur deux lignes s'ils ne tiennent pas. La suggestion devient une pastille « Choisir un défi » (drapeau, chevron ; la phrase d'accroche passe en indication VoiceOver). Le libellé VoiceOver et l'actualisation de 400 ms ne changent pas.
- **Mac, popover.** La même carte, en version native compacte, sous l'anneau. Un clic ouvre le détail dans le popover.
- **Sans défi actif, rien n'apparaît.** Réglages › Défis propose « Afficher une suggestion de défi sur Aujourd'hui » (éteint par défaut). Sinon, les défis restent découverts par les Réglages.
- **Accessibilité.** La carte se lit : « Défi Un verre au réveil, 3 jours validés sur 7, jour 4 en cours ».

## 7. Fichiers et cibles

- **Core (pur, testé).**
  - `GoalBonus`, `UsageReasonGate`, `HealthReconciler`, `Challenge` (catalogue et évaluation), `ChallengeState` (codage des réglages) ;
  - les extensions de `ReminderPlanner` (programmes) ;
  - `GoalBonusState`, qui code `goalBonus`.
- **HydroBariOS (seul endroit qui importe HealthKit, WeatherKit et CoreLocation).** `HealthWriter`, `WorkoutObserver`, `HeatService`, la plaque de bonus, les sections de réglages Santé et Objectif adaptatif, et la carte Défi version iPhone.
- **HydroBarUI ou HydroBar (Mac).** Les réglages Programmes et Défis, partagés quand c'est possible, et la carte Défi version Mac.
- **Gardes.** `check-core-imports.sh` doit refuser HealthKit, WeatherKit et CoreLocation dans le Core, comme CloudKit.
- **Entitlements iPhone.**
  - `com.apple.developer.healthkit` = true ;
  - `com.apple.developer.healthkit.background-delivery` = true ;
  - `com.apple.developer.weatherkit` = true.
- **Info.plist iPhone.** `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` et `NSLocationWhenInUseUsageDescription`, en 9 langues via `InfoPlist.xcstrings` s'il existe, sinon créé. Plus `HBHealthKitEnabled` et `HBWeatherKitEnabled` = `$(CODE_SIGNING_ALLOWED)`.
- **PrivacyInfo.xcprivacy** à mettre à jour (données de santé, localisation approximative non collectée), ainsi que **PRIVACY.md**.

## 8. Étapes manuelles d'Antoine

1. App ID `com.adxcool.HydroBar`, côté iPhone : activer **HealthKit**, y compris la livraison en arrière-plan.
2. Activer **WeatherKit**, à la fois dans les Capabilities de l'App ID et dans l'onglet App Services.
3. Régénérer le profil iPhone.
4. Dans App Store Connect, remplir les déclarations de confidentialité : santé (non liée, non utilisée pour du suivi) et localisation approximative (non collectée).

Tant que ces étapes ne sont pas faites, les builds signés échouent. Les builds non signés et l'intégration continue ignorent Santé et Météo.

## 9. Tests

**Core :**
- `GoalBonus` : seuils, arrondis, marche contre sport, chaleur 28 et 32 °C, plafond, idempotence, exclusion par le profil médical, garde de fin de journée.
- `HealthReconciler` : à écrire, à supprimer, version changée, date d'activation.
- `UsageReasonGate`.
- `GoalBonusState` : clé du jour, expiration, cumul, plafond.
- Les 6 défis, jour par jour, y compris les jours `missed` affichés neutres, le changement d'heure, et la boisson perso ignorée.
- `ChallengeState` : codage, historique limité à 20.
- `ReminderPlanner` avec les programmes : réveil sauté si une prise existe, coucher qui remplace le dernier rappel, aucun rappel si les rappels sont coupés, jours de repos.

**Manager :** l'objectif du jour avec bonus, la synchronisation des nouvelles clés (`SyncedSettings`), et le fait qu'aucune clé de Santé ne soit synchronisée.

**Visuel :** des captures iPhone au simulateur, avec des arguments de debug :
- `-HBBonus workout|heat` pour la plaque ;
- `-HBChallenge wakeGlass:3` pour une carte au jour 3 ;
- `-HBChallenge end:6` pour le bilan ;
- `-HBSettings programs|health|adaptive|challenges` pour les réglages.
Pas de capture Mac, car l'app Mac de test partage les données réelles. Les écrans Mac vont dans la liste de recette.

**Non-régression :** tous les tests existants, les gardes, la compilation iOS et App Store, SwiftLint sans erreur ni nouvel avertissement.

## 10. Hors périmètre

- Lire l'eau des autres apps dans Santé.
- Santé sur Mac.
- Montants et seuils réglables.
- Défis personnalisés, plusieurs défis en même temps, badges.
- Rappels selon le lieu (1.1).
- Corrélations sommeil/activité (1.1).
- Apple Watch (sous-projet 5).
- Mascotte (sous-projet 6).
