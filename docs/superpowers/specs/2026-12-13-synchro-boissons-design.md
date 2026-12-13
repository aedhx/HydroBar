# HydroBar : synchro iCloud et types de boissons (sous-projet 2)

Date : 13 décembre 2026. Branche : `aedhx/ios-sync-boissons`, partie de `aedhx/ios-site-identity` à `38c3dc2` (le sous-projet 1 attend sa recette sur iPhone). Ordre de fusion prévu : `ios-site-identity`, puis `ios-gamification`, puis cette branche, rebasée à chaque étape.

## 1. Pourquoi

- **Synchro.** L'iPhone est le compagnon du Mac. Une boisson notée sur l'un doit apparaître sur l'autre, sans compte ni serveur, grâce à l'iCloud privé de l'utilisateur.
- **Types de boissons.** Ils changent le format des données. On les fait en même temps que la synchro, pour ne migrer qu'une seule fois.
- **Mac 2.1.** C'est le premier sous-projet qui modifie volontairement l'app Mac. Elle reste d'apparence native, et la règle « Mac identique à l'octet » des sous-projets précédents ne s'applique pas ici.

Ce document remplace le § 4 de `2026-12-13-hydrobar-ios-design.md` sur trois points :
- la synchro est gratuite (pas réservée à HydroBar+) ;
- les réglages passent par CloudKit et non par `NSUbiquitousKeyValueStore` ;
- les boissons (F9) entrent dans le périmètre.

## 2. Décisions (validées par Antoine le 13 décembre)

| Sujet | Décision |
|---|---|
| Comptage | **Coefficient appliqué.** Un café de 250 ml compte pour 200 ml. Le journal affiche le volume bu et la part comptée. L'objectif, l'anneau, l'allure, les rappels, la série et les statistiques utilisent tous la part comptée. |
| Catalogue | **8 boissons intégrées + boissons perso.** Les boissons perso ont un nom, une icône et un coefficient. Pas d'alcool intégré, pas de coefficient négatif. |
| Saisie | **Touches typées.** Chaque touche rapide est « boisson + volume », eau par défaut. Le formulaire « Ajouter une boisson » propose tous les types. L'eau reste en un clic. |
| Périmètre de la synchro | **Tout ce qui existe sur les deux plateformes, rappels compris** (§ 6.3). Les réglages propres à un seul appareil restent locaux. |
| Mac | **Synchro dans les deux versions** : App Store, et DMG Developer ID avec un profil de provisionnement intégré. |
| Activation | **Automatique et désactivable.** Si un compte iCloud est disponible, la synchro démarre après une sauvegarde JSON automatique. L'interrupteur « Synchroniser avec iCloud » la coupe. La première synchro fusionne les historiques sans rien perdre. |
| Technique | **CKSyncEngine**, avec `intakeLog.json` qui reste la source de vérité de chaque appareil. CloudKit n'est qu'un transport. |
| Gratuité | Synchro gratuite en v1. Un verrou dans le code (`SyncEntitlement`) permettra de la rendre payante plus tard, en gardant l'accès des premiers utilisateurs. En v1, il renvoie toujours « débloqué ». |
| Validation | Antoine valide l'ensemble et fera la recette à la fin, sans validation intermédiaire. |

## 3. Les boissons

### 3.1 Catalogue intégré

Les identifiants sont stables et ne sont jamais traduits. Les noms le sont, dans les 9 langues.

| id | Nom (fr) | Coef. | Symbole SF | Teinte |
|---|---|---|---|---|
| `water` | Eau | 1,0 | `drop.fill` | eau (`water`) |
| `sparkling` | Eau gazeuse | 1,0 | `bubbles.and.sparkles.fill` | eau claire (`waterLight`) |
| `tea` | Thé / tisane | 0,9 | `cup.and.saucer.fill` | ambre |
| `coffee` | Café | 0,8 | `mug.fill` | brun |
| `milk` | Lait | 0,9 | `carton.fill` | crème |
| `juice` | Jus | 0,8 | `waterbottle.fill` | orange |
| `soda` | Soda | 0,6 | `takeoutbag.and.cup.and.straw.fill` | rouge |
| `soup` | Soupe / bouillon | 0,9 | `fork.knife` | vert sauge |

- **Disponibilité des symboles.** Chaque symbole doit exister sur iOS 18 et macOS 15. Le plan vérifie chacun et remplace celui qui manquerait par un symbole proche.
- **Teintes.** Elles forment une petite palette nommée `DrinkPalette`, dans le Core en valeurs RGB, avec 10 teintes. Les boissons perso y puisent aussi.
- **Règles de couleur.** Le vert reste réservé à l'objectif atteint, donc « vert sauge » est désaturé et jamais `goal`. L'anneau garde l'eau : les teintes de boisson apparaissent seulement sur les pastilles, les icônes et la répartition des statistiques.

### 3.2 Boissons perso

`DrinkKind { id: String, name: String, symbol: String, tint: Int, factor: Double, archived: Bool, modifiedAt: Date }`

- **`id`** : un UUID pour une boisson perso.
- **`symbol`** : choisi dans une liste fermée d'environ 24 symboles SF vérifiés sur les deux plateformes.
- **`tint`** : un index dans `DrinkPalette`.
- **`factor`** : de 0,0 à 1,2, par pas de 0,05.
- **`name`** : de 1 à 30 caractères.
- **Suppression.** « Supprimer » une boisson perso la **met en archive** : elle disparaît des sélecteurs et des touches, mais les prises passées gardent son nom et son icône. Une touche rapide qui la portait revient à l'eau, au même volume.

### 3.3 La prise porte son coefficient

`IntakeEvent` gagne deux champs : `drinkID: String?` (nil = eau) et `factor: Double?` (nil = 1,0).

- **Coefficient figé.** Le coefficient est copié dans la prise au moment de la saisie. Modifier plus tard le coefficient d'une boisson perso ne réécrit pas l'historique, et deux appareils calculent toujours le même total.
- **Part comptée.** `hydratedMl = amountMl * (factor ?? 1)`. Toutes les sommes du code (`total`, `HistoryEntry`, allure, série, statistiques, widget, export CSV) passent par `hydratedMl`, jamais par `amountMl`. Le plan recense chaque site d'appel ; un test de garde vérifie que `amountMl` n'est plus sommé hors de `IntakeEvent`.
- **Limites.** `HydrationLimits` valide le **volume** bu (`amountMl`), comme aujourd'hui.
- **Prises immuables.** Une prise ne se modifie pas. Pour corriger, on supprime (avec annulation) puis on rajoute, comme aujourd'hui. Les prises n'ont donc jamais de conflit d'écriture.
- **Apple Santé (sous-projet 4).** Les échantillons `dietaryWater` porteront la part comptée. On le note ici pour ne pas avoir à rouvrir le format.

### 3.4 Touches rapides typées

- **Format.** `presetsMl: [Double]` devient `presets: [QuickPreset]`, avec `QuickPreset { ml: Double, drinkID: String }`. La nouvelle clé s'appelle `quickPresets`, en JSON.
- **Migration.** Chaque volume existant devient une touche d'eau. L'ancienne clé est lue une fois puis laissée en place, pour pouvoir revenir en arrière.
- **Apprentissage.** Les touches qui apprennent (`PresetSuggestionBanner`) proposent désormais « boisson + volume ». Une suggestion se base sur les prises répétées du même type et du même volume.
- **Affichage.**
  - **iPhone.** Une touche d'eau garde son apparence actuelle. Une touche typée montre en plus une petite icône de la boisson, avec sa teinte, au-dessus du volume.
  - **Mac.** Les boutons du popover affichent l'icône et le volume. Le réglage des touches rapides gagne un menu « Boisson » par touche.
  - **Widgets.** Ils affichent l'icône sur les touches typées. Le maintien pour remplir de l'iPhone ajoute toujours de l'eau.

### 3.5 Où l'on choisit une boisson

- **« Ajouter une boisson ».** C'est le formulaire `PastDrinkForm` sur iPhone et sur Mac. Il gagne une rangée de pastilles de boissons, eau sélectionnée par défaut, puis le volume et l'heure comme aujourd'hui. Les boissons masquées n'y figurent pas, et une pastille « Toutes… » ouvre la liste complète.
- **Réglages › Boissons**, sur les deux plateformes :
  - afficher ou masquer chaque boisson intégrée (l'eau ne se masque pas) ;
  - créer, modifier ou archiver une boisson perso ;
  - les coefficients des boissons intégrées sont affichés mais ne se modifient pas.
- **Journal.** Chaque ligne montre l'icône de la boisson. Hors eau, la ligne affiche « 250 ml · compte 200 ml ».
- **Statistiques.** Une carte « Boissons » montre la répartition de la période en part comptée : une barre empilée et ses légendes, sur 30 jours. Elle n'apparaît que si au moins une boisson autre que l'eau a été bue sur la période.
- **Raccourcis et Siri.** `AddWaterIntent` gagne un paramètre facultatif « Boisson » (une `AppEntity` des boissons visibles). La file des prises du widget transporte `drinkID` : la valeur passe de `[t, ml]` à `[t, ml, drinkID]`, et un tableau de 2 éléments reste lu comme de l'eau.
- **Notifications.** Les actions des rappels ajoutent de l'eau, sans changement.

## 4. Le journal en version 3

`IntakeLog.currentVersion = 3`. Ce qui change dans `intakeLog.json` :

| Champ | v2 | v3 |
|---|---|---|
| `events[]` | id, date, amountMl, isAggregate, bottle | + `drinkID?`, `factor?` |
| `dailyGoals` | `{ "yyyy-MM-dd": ml }` | `{ "yyyy-MM-dd": { "ml": …, "setAt": date } }` |
| `deletedIDs` | — | `{ "UUID": date de suppression }` (pierres tombales) |
| `customDrinks` | — | `[DrinkKind]` |

- **Lecture.** Le décodeur lit le v2 tel quel :
  - les champs absents prennent leur valeur par défaut ;
  - un objectif du jour donné en simple nombre devient `{ ml, setAt: distantPast }`.
  
  Un fichier dont la `version` est **supérieure** à 3 n'est jamais réécrit. L'app passe en lecture seule et affiche « Mets HydroBar à jour sur cet appareil ». C'est ce qui protège un Mac resté en 2.0 face à un iPhone plus récent, et inversement.
- **Écriture.** Elle se fait toujours en v3. Avant la première écriture v3, l'ancien fichier est copié en `intakeLog.v2-backup.json`, une seule fois.
- **Suppression.** Supprimer une prise la retire de `events` et ajoute son UUID à `deletedIDs`. `merge` (import et synchro) ignore toute prise dont l'UUID est dans `deletedIDs` : **la suppression gagne toujours**. Annuler une suppression retire la pierre tombale et remet la prise.
- **Durée de vie.** Les pierres tombales sont gardées sans limite (quelques Ko par an).
- **Objectifs du jour.** Ils se fusionnent au plus récent `setAt`. La règle actuelle de l'import (« un objectif existant n'est jamais écrasé ») devient « le plus récent gagne ». Une sauvegarde ancienne ne bat donc jamais un objectif récent.
- **Boissons perso.** Elles se fusionnent au plus récent `modifiedAt`.
- **Import et export.**
  - La sauvegarde JSON exporte le v3 complet.
  - L'import accepte le v2, le v3 et l'ancien tableau `[HistoryEntry]`, et respecte les pierres tombales.
  - Le CSV garde ses colonnes, avec `amount_ml` = la part comptée du jour. Il gagne une colonne `volume_ml` (le volume bu), ajoutée à la fin pour ne pas casser les tableurs existants.

## 5. La synchro

### 5.1 Architecture

- **`HydroBarCore`, pur et testable sans iCloud.**
  - `SyncRecord` est une valeur neutre : `kind` (intake, goal, drink, setting), `name` (l'identifiant de l'enregistrement), `fields: [String: SyncValue]` et `modifiedAt`.
  - `SyncMapper` convertit `IntakeEvent`, l'objectif du jour, `DrinkKind` et un réglage, dans les deux sens.
  - `SyncMerge` applique un lot distant au journal et aux réglages, puis renvoie le nouvel état et la liste de ce qui a changé.
  - `SyncEntitlement` est le verrou de gratuité.
  - `SyncState` est l'état affiché : désactivée, en cours, à jour, sans compte, quota plein, erreur, ou version plus récente ailleurs.
- **`HydroBarSync/`, nouveau dossier**, le seul à importer CloudKit. Il est compilé dans l'app Mac et l'app iPhone, jamais dans les widgets.
  - `SyncCoordinator` possède le `CKSyncEngine`.
  - `RecordCodec` convertit `SyncRecord` en `CKRecord`, dans les deux sens.
  - `SyncStateStore` persiste l'état sérialisé du moteur dans `Application Support/HydroBar/syncEngineState.data`.
- **CloudKit.**
  - Conteneur `iCloud.com.adxcool.HydroBar`, base privée, une zone personnalisée `HydroBar`.
  - Types d'enregistrement : `Intake`, `DayGoal`, `Drink` et `Setting`.
- **Branchement.**
  - Envoi : `HydrationStore.changes` déjà existant alimente les changements en attente du moteur. Il gagne `drinksChanged`, et `removed` porte maintenant ses pierres tombales.
  - Réception : les changements distants entrent par une nouvelle méthode `HydrationStore.applyRemote(_:)`. Elle n'empile **rien** dans la pile d'annulation et n'émet pas de changement local, pour éviter de renvoyer ce qu'on vient de recevoir.
- **Widget.** Seule l'app principale synchronise. Le widget continue à déposer ses prises dans la file de l'App Group, et l'app les reprend puis les envoie.

### 5.2 Enregistrements et conflits

| Donnée | Enregistrement (`recordName`) | Règle |
|---|---|---|
| Prise | `Intake` / UUID ; champs `date`, `amountMl`, `isAggregate`, `bottle`, `drinkID`, `factor`, `deletedAt?` | les prises s'additionnent. Une suppression enregistre la même fiche avec `deletedAt` et **gagne toujours**. Une fiche reçue avec `deletedAt` devient une pierre tombale locale. |
| Objectif du jour | `DayGoal` / `yyyy-MM-dd` ; `ml`, `setAt` | le plus récent `setAt` gagne |
| Boisson perso | `Drink` / id ; tous les champs de `DrinkKind` | le plus récent `modifiedAt` gagne |
| Réglage | `Setting` / clé ; `value` (JSON), `modifiedAt` | le plus récent gagne, clé par clé |

- **Pourquoi garder la fiche supprimée.** On la conserve avec `deletedAt` au lieu de supprimer l'enregistrement CloudKit. Ainsi, un appareil qui revient après des mois et renvoie tout son historique ne ressuscite rien.
- **Conflit côté serveur.** Si CloudKit répond `serverRecordChanged`, `SyncMerge` applique la règle du tableau sur les deux versions et renvoie le résultat.
- **Fuseaux horaires.** Les dates sont absolues. Chaque appareil range les prises dans les jours de son fuseau local, comme aujourd'hui.

### 5.3 Cycle de vie

1. **Démarrage.** Au lancement, si `SyncEntitlement` est débloqué, que l'interrupteur est actif et que le compte iCloud est disponible, le coordinateur crée le moteur à partir de l'état sauvegardé.
2. **Première synchro sur un appareil.**
   - Une sauvegarde JSON automatique est écrite dans `Application Support/HydroBar/Backups/avant-synchro-<date>.json`.
   - Le moteur crée la zone, récupère tout, et `SyncMerge` fusionne.
   - Puis tout l'historique local est mis en attente d'envoi. Les UUID déjà présents dans iCloud ne sont pas renvoyés.
3. **En continu.**
   - CKSyncEngine planifie les envois et les récupérations, réagit aux notifications silencieuses et gère le hors ligne et les relances.
   - L'app demande aussi une récupération à chaque passage au premier plan (iPhone) et à l'ouverture du popover (Mac), au plus une fois toutes les 30 s.
4. **Interrupteur coupé.** Le moteur s'arrête et son état est effacé. Les données locales et iCloud restent intactes. Le réactiver refait une première synchro, sans perte grâce aux pierres tombales.
5. **Changement de compte iCloud.**
   - Déconnexion : synchro en pause, état « Aucun compte iCloud », données locales intactes.
   - Connexion à un **autre** compte : sauvegarde automatique, puis synchro en pause avec la question « Nouveau compte iCloud. Fusionner tes données avec ce compte ? » (Fusionner / Garder séparé).
   - L'app n'efface jamais rien d'elle-même.
6. **Erreurs.**
   - Quota plein : état « iCloud est plein », données locales intactes, nouvelle tentative au prochain lancement.
   - Réseau absent : géré par le moteur.
   - Données d'une version plus récente reçues (champ `schema` > 3 sur une fiche) : la fiche est ignorée et l'état devient « Mets HydroBar à jour sur cet appareil ».

### 5.4 Ce qui se passe à la réception

- **Rafraîchissement.** Une prise reçue met à jour l'anneau, le journal, le widget (rafraîchissement retardé de 0,5 s, comme aujourd'hui), l'allure et les rappels.
- **Rappels.** Une prise reçue repousse le prochain rappel de cet appareil, comme une prise locale.
- **Notification en attente.** Une prise reçue retire de l'appareil la notification de rappel déjà affichée et non traitée (`removeDeliveredNotifications`). Si l'on boit après le rappel sur l'iPhone, le rappel déjà affiché sur le Mac disparaît.
- **Fête de l'objectif.** La fête (`GoalCelebrator`) peut se déclencher sur une prise reçue, avec la même règle « une fois par jour et par appareil ».
- **Ce qui ne bouge pas.** Une prise reçue ne joue ni retour haptique ni son, et ne touche pas la pile d'annulation.

## 6. Les réglages

### 6.1 Le mécanisme

- **`SyncedSettings`.** Ce module du Core décrit chaque réglage synchronisé : sa clé, son type et sa valeur par défaut.
- **Écriture.** Chaque écriture locale d'un réglage synchronisé enregistre aussi `settingsStamps[clé] = maintenant`, dans `UserDefaults.standard`, puis met la fiche `Setting` en attente d'envoi.
- **Réception.** Une fiche reçue n'est appliquée que si son `modifiedAt` est plus récent que le tampon local.
- **Sans boucle.** L'application d'une valeur reçue passe par un chemin qui ne regénère pas de tampon.
- **Où vivent les clés.** Les clés `@AppStorage` actuelles restent où elles sont. Le module intercepte leurs écritures au niveau de `HydrationManager`, là où elles sont déjà centralisées.

### 6.2 Synchronisés (existent sur les deux plateformes)

- **Objectifs** : `targetMl`, `weekdayGoals`.
- **Saisie** : `quickPresets`, `selectedUnit`, `dismissedPresetSuggestions`.
- **Jours et horaires** : `activeHoursStart`, `activeHoursEnd`, `dayPlan` (jours de travail, jours off, congés).
- **Gourde** : `bottleModeEnabled`, `bottleCapacityMl`.
- **Rappels, comme décidé** : `notificationsEnabled`, `notificationInterval`, `customNotificationMinutes`, `adaptiveReminders`, `lastCallEnabled`, `remindersSnoozedUntil`, `weeklySummaryEnabled`.
- **Boissons** : la liste des boissons intégrées masquées (`hiddenDrinks`).
- **Après la fusion de la branche gamification** : `showStreak` et les pauses de série (`streakPauses`, synchronisées comme un seul réglage, la liste la plus récente gagne). Les jalons déjà fêtés (`celebratedMilestones`) se fusionnent par union, pour qu'un jalon ne soit pas fêté deux fois.

### 6.3 Restent sur l'appareil

- **Propres à la plateforme ou au système** :
  - `menuBarIconStyle`, `coloredMenuBarIcon` ;
  - le raccourci clavier global ;
  - le lancement à l'ouverture de session ;
  - `holdRemindersDuringCalls`, `focusModeAutoSync`, `focusFilterQuiet`, `focusDayKind` ;
  - `doNotDisturb`, piloté par le mode Concentration de l'appareil ;
  - `appLanguage` (la langue est un choix d'appareil) ;
  - `debugModeEnabled` ;
  - `allowDestructiveDeepLinks` (sécurité).
- **État interne de l'appareil** : `todayLogExpanded`, `lastWaterAddedDate`, `lastResetDate`, `lastGoalCelebrationDay`, `lastWeeklySummaryWeek`, `bottleNumber`, `bottleDay`, `currentMl` (ancien format).
- **Rappels en double.** Avec les rappels synchronisés, les deux appareils peuvent sonner à la même heure si rien n'a été bu. C'est accepté pour la v1. § 5.4 en limite l'effet : boire sur un appareil repousse et efface le rappel de l'autre. L'option « un seul appareil sonne » est reportée.

## 7. Interface de la synchro

- **iPhone, Réglages › Données** : une section « iCloud ».
  - Interrupteur « Synchroniser avec iCloud ».
  - Ligne d'état : « À jour · il y a 2 min », « Synchronisation… », « Aucun compte iCloud », « iCloud est plein », ou « Mets HydroBar à jour sur cet appareil ».
  - Bouton « Synchroniser maintenant ».
  - Note : « Tes données passent par ton iCloud privé. HydroBar n'a pas de serveur. »
- **Mac, Réglages › Données** : la même section, en composants natifs.
- **Accueil iPhone.** Au premier lancement, s'il y a un compte iCloud, l'app attend au plus 3 s une première récupération avant de proposer l'onboarding. Si des données arrivent (par exemple celles du Mac), l'onboarding est sauté et l'app ouvre directement Aujourd'hui avec ses réglages.
- **Sans compte iCloud.** Aucun bandeau sur l'écran principal : l'état n'apparaît que dans les Réglages. L'app reste entièrement locale.

## 8. Signature et capacités

- **Entitlements.**
  - **App Mac et app iPhone** : `com.apple.developer.icloud-container-identifiers` = `iCloud.com.adxcool.HydroBar` et `com.apple.developer.icloud-services` = `CloudKit`.
  - **App iPhone** : `aps-environment`.
  - **App Mac** : `com.apple.developer.aps-environment`.
  - **Mode d'arrière-plan de l'iPhone** : `remote-notification`.
  - **Widgets** : inchangés.
- **Réseau.** CloudKit passe par le service système, donc l'app Mac sandboxée n'a pas besoin de `com.apple.security.network.client`. Le contrôle de `build-appstore.sh` (« pas d'accès réseau sortant ») reste valide. Le plan le vérifie dès la première tâche ; si c'était faux, il s'arrête et le signale.
- **DMG Developer ID.** `build-dmg.sh` intègre un profil de provisionnement Developer ID qui porte iCloud. L'app du DMG n'est pas sandboxée (backlog B-20), ce qui n'empêche pas CloudKit.
- **À faire par Antoine** (le code n'en dépend pas pour compiler ni pour les tests) :
  1. créer le conteneur `iCloud.com.adxcool.HydroBar` ;
  2. cocher iCloud/CloudKit et Push sur l'App ID `com.adxcool.HydroBar` ;
  3. régénérer les profils, dont un profil Developer ID pour le DMG ;
  4. avant la sortie, déployer le schéma CloudKit en production depuis la console CloudKit.
- **Builds de test.** Les builds de test et la CI (`CODE_SIGNING_ALLOWED=NO`) compilent sans profil. Le coordinateur détecte l'absence de conteneur et reste en état « désactivée ».

## 9. Tests

- **Core, sans CloudKit** :
  - décodage v2 → v3 et refus d'écrire une version supérieure ;
  - `hydratedMl` partout, avec le test de garde ;
  - les pierres tombales, y compris le retour d'un appareil resté hors ligne avec une prise supprimée ailleurs ;
  - la fusion des objectifs et des boissons au plus récent ;
  - `SyncMapper` aller-retour ;
  - `SyncMerge` : deux journaux croisés, doublons, suppression contre ajout, `serverRecordChanged` ;
  - `SyncedSettings` : tampons, absence de boucle, clé inconnue ignorée ;
  - les touches typées et la migration `presetsMl` ;
  - la file du widget avec `drinkID` et l'ancien format ;
  - l'import et l'export v3 ;
  - le CSV avec `volume_ml`.
- **`HydroBarSync`** :
  - `RecordCodec` aller-retour avec de vrais `CKRecord`, qui se construisent hors ligne ;
  - le coordinateur, derrière un protocole `SyncEngineDriving` simulé dans les tests : démarrage, interrupteur, changement de compte et erreurs.
- **Sur appareils (recette d'Antoine)** : deux appareils réels avec le même compte iCloud.
  - Ajout, suppression et annulation croisés.
  - Mode avion puis retour.
  - Première synchro avec deux historiques.
  - Changement de compte.
  - Rappel effacé sur l'autre appareil.
  - DMG et version App Store.
- **Arguments de lancement de débogage** (dans `#if DEBUG`) :
  - `-HBSync off` force la synchro à l'arrêt ;
  - `-HBSyncState <état>` affiche un état pour les captures ;
  - `-HBDrinks demo` remplit le journal avec des boissons variées.

## 10. Hors périmètre

- La caféine (milligrammes, limite du soir).
- L'alcool et les coefficients négatifs.
- Modifier une prise passée : on supprime puis on rajoute.
- « Un seul appareil sonne ».
- Le partage familial des données.
- Apple Santé, qui arrive au sous-projet 4 et portera la part comptée.
- L'Apple Watch.
