# Modèle économique : HydroBar gratuit + pack « Soutenir HydroBar »

Date : 16 décembre 2026. Branche : `aedhx/ios-soutien`, créée depuis `aedhx/ios-onboarding-why` (07e767a).
Décisions d'Antoine, prises le 16 décembre 2026. Il a choisi chaque fois l'option recommandée.

## 1. But et principes

- **Objectif :** couvrir les frais, soit environ 100 à 200 € par an (adhésion Apple à 99 € par an, plus les outils). Il ne s'agit pas de maximiser le revenu.
- **Tout est gratuit**, sur Mac comme sur iPhone : toutes les fonctions, synchro iCloud comprise. Pas d'abonnement, pas de compte, pas de serveur.
- **Un achat unique, « Soutenir HydroBar », à prix libre.** Trois paliers (2,99 €, 4,99 € et 9,99 €) débloquent exactement la même chose, et uniquement du cosmétique.
- **Une sollicitation calme.** On la trouve dans Réglages, avec un aperçu des éléments verrouillés. Une seule mention en tout, après le 7e jour régulier. Jamais de fenêtre au lancement, jamais de relance.
- **Ordre de grandeur :** il reste environ 3,20 € par pack (moyenne de 4,50 €, moins la TVA et 15 % de commission Apple). Il faut donc 35 à 65 packs par an.

## 2. Les trois versions de l'app

| Version | Comment on la reconnaît | Le pack |
|---|---|---|
| iPhone (App Store) | toujours | achat StoreKit |
| Mac App Store | condition de compilation `APP_STORE` | achat StoreKit |
| Mac DMG (GitHub, open source) | sans `APP_STORE` | **tout est débloqué d'office**. La section « Soutenir » renvoie vers GitHub Sponsors (`https://github.com/sponsors/aedhx`) et vers la fiche du Mac App Store |

- **Règle App Store 3.1.1 :** les versions App Store (iPhone et Mac) n'affichent **aucun** lien vers GitHub Sponsors, ni vers un autre moyen de paiement.
- **Builds Debug :** le Mac Debug se comporte comme le DMG. L'iPhone Debug passe par StoreKit, avec le fichier de configuration local (voir § 8).

## 3. Les produits StoreKit

- **Trois produits non consommables**, à créer dans App Store Connect :
  - `com.adxcool.HydroBar.support.small` à 2,99 € ;
  - `com.adxcool.HydroBar.support.medium` à 4,99 € ;
  - `com.adxcool.HydroBar.support.large` à 9,99 €.
- **Partage familial :** activé pour les trois.
- **Débloqué** veut dire qu'un de ces trois produits figure dans `Transaction.currentEntitlements`, vérifié et non remboursé. Un achat fait sur Mac vaut sur iPhone, et inversement, puisque l'iPhone et le Mac partagent la même fiche App Store.
- **« Restaurer mes achats »** appelle `AppStore.sync()`. Apple l'exige.
- **Achat en cours, annulé ou en attente** (« Ask to Buy ») : l'état revient à « verrouillé ». Les boutons se réactivent, sans message d'erreur alarmant. Une erreur réelle affiche une ligne discrète.
- **Écoute permanente :** l'app écoute `Transaction.updates` dès son lancement, pour les achats en attente et les remboursements.

## 4. Les acheteurs de l'ancienne version payante

Le Mac App Store vend HydroBar 1,99 € depuis le 4 novembre 2026. La fiche passera en gratuit quand l'iPhone sortira.

- **La règle :** sur une version App Store, la copie compte comme « ancien acheteur » si `AppTransaction.shared` (vérifiée) a une `originalPurchaseDate` antérieure à la constante `SupportPack.paidEraEnd: Date?`, et seulement si son `environment` vaut `.production`. Une copie sandbox, TestFlight, Xcode ou App Review n'est jamais un ancien acheteur : sinon les boutons d'achat seraient invisibles pour les testeurs et pour l'App Review (le thank-you se voit avec `-HBSupport legacy` en debug).
- **`paidEraEnd == nil`** veut dire que l'app est encore payante. Tant que la fiche n'est pas passée en gratuit, toute copie App Store vérifiée est donc un ancien acheteur. Oublier de régler la date ne fait qu'offrir le pack, sans jamais le retirer à un acheteur.
- **Au lancement**, Antoine choisit le jour J où le prix passe à 0, règle `paidEraEnd = J` dans le build soumis à l'App Review avant J, et programme le passage à 0 € pour J. C'est une étape de la checklist de `docs/PUBLICATION_MAC_APP_STORE.md`.
- **Un ancien acheteur a le pack d'office**, avec le même remerciement qu'un acheteur du pack.
- **Si `AppTransaction` échoue** (hors ligne, environnement inconnu), on ne conclut rien. On garde la dernière valeur connue, mise en cache localement sous la clé `supportLegacyCache`, puis on réessaie au prochain lancement.

## 5. Le contenu du pack (uniquement du cosmétique)

L'élément par défaut de chaque famille reste gratuit. Toutes les fonctions restent gratuites.

### 5.1 Couleurs de l'anneau et de l'eau (iPhone, widget, Mac)

Un `enum RingTheme: String` dans Core contient des données pures, des couleurs en hexadécimal `UInt32`. Chaque thème définit `water`, `waterLight`, `goal` et `goalLight`. Le second tour de l'anneau en est dérivé, comme aujourd'hui.

| Thème | Accès | water | waterLight | goal | goalLight |
|---|---|---|---|---|---|
| `ocean`, « Océan » (défaut) | gratuit | 0x0a84ff | 0x64d2ff | 0x30d158 | 0x66d4cf |
| `lagoon`, « Lagon » | pack | 0x00a3a3 | 0x5ee6d8 | 0x7ed957 | 0xc5f27a |
| `amber`, « Ambre » | pack | 0xff9f0a | 0xffd166 | 0x30d158 | 0x9be15d |
| `coral`, « Corail » | pack | 0xff6b5a | 0xffb199 | 0xffd60a | 0xffe680 |
| `violet`, « Violet » | pack | 0x8e5cf6 | 0xc4a7ff | 0xff7ad9 | 0xffc2ec |

- **Sur iPhone,** `WaterRingView` lit ses couleurs dans la valeur d'environnement `@Environment(\.ringColors)` (`RingColors`, HydroBarBrand), dont la valeur par défaut est `RingColors(.ocean)`. Les écrans posent le thème avec le modificateur `.ringTheme(_:)`. Les constantes `Brand.water*` et `Brand.goal*` restent la palette Océan.
- **Sur Mac, la palette Océan garde les couleurs système actuelles** (`.blue`, `.cyan`, `.green`, `.mint`), pour que rien ne change visuellement par défaut. Les autres thèmes utilisent les valeurs hexadécimales.
- **Ce qui suit le thème choisi sur Mac :** `ProgressRingView`, l'icône colorée de la barre de menus (`MenuBarIconView`, `createPercentageImage`) et l'aperçu des Réglages.
- **Le widget iPhone** lit le thème dans le cliché de l'App Group, via un nouveau champ optionnel `ringTheme: String?` de `HydrationSnapshot`. Un ancien cliché reste lisible.
- **Les couleurs qui ne changent pas :** les couleurs sémantiques hors anneau (alerte, sécurité, vitres) et les couleurs des boissons.

### 5.2 Fonds d'écran (iPhone)

Un `enum WallpaperStyle: String` contient les palettes de `WallpaperView`, qui reçoit le style en paramètre. Chaque palette donne :
- les 4 arrêts du dégradé ;
- les 2 taches ;
- les 5 rubans, avec les mêmes opacités qu'aujourd'hui ;
- la tache marine.

La géométrie ne change pas.

| Style | Accès | Dégradé (4 arrêts) | Taches | Rubans (5) | Tache marine |
|---|---|---|---|---|---|
| `origin`, « Origine » (défaut) | gratuit | les valeurs actuelles | les valeurs actuelles | les valeurs actuelles | les valeurs actuelles |
| `night`, « Nuit » | pack | 0x1b2a4a, 0x16224a, 0x101a3e, 0x0a1030 | 0x2c3f6e, 0x1a2660 | 0x26407a, 0x1f3a8a, 0x2a4f7a, 0x3a5fa8, 0x2a4f7a | 0x0b1440 |
| `aurora`, « Aurore » | pack | 0x7a5ca8, 0x5a6ab8, 0x3f86a6, 0x2b9a8c | 0xb06aa8, 0x3f6ac0 | 0x8a6ad0, 0x5a7ad8, 0x4fb0a6, 0x7ab0ec, 0x4fb0a6 | 0x3a2a7a |
| `lagoon`, « Lagon » | pack | 0x4fb39a, 0x2f9aa0, 0x1f7aa8, 0x17508a | 0x6ac9a0, 0x1f6a9a | 0x3fa6a4, 0x2a86b0, 0x4fc0a6, 0x6ad0d0, 0x4fc0a6 | 0x16406e |

- **Où le style s'applique :** sur Aujourd'hui, dans les feuilles (Statistiques, Série, Journal) et dans l'accueil.
- **Le widget** garde le fond Origine, pour éviter la lourdeur d'un fond par style dans le cliché.

### 5.3 Icônes d'app (iPhone)

- **Quatre icônes alternatives :** `AppIcon-Night`, `AppIcon-Lagoon`, `AppIcon-Amber` et `AppIcon-Coral`. Ce sont des jeux d'icônes de 1024 px, générés à partir de `AppIcon-1024.png`, assombri pour Nuit et décalé en teinte pour les autres.
- **Réglages de compilation :** `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` et `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES` sur la cible HydroBariOS.
- **Changement d'icône :** `UIApplication.shared.setAlternateIconName`. L'icône par défaut reste gratuite.
- **Après un remboursement**, l'icône choisie reste en place. On ne force pas de changement, puisque iOS affiche alors une alerte. En revanche, on ne peut plus en choisir une autre du pack.

### 5.4 Icône de la barre de menus Mac

`MenuBarIconStyle` gagne deux cas du pack :
- `drop` : une goutte qui se remplit ;
- `gauge` : une jauge verticale arrondie.

- **Le dessin :** ce sont des images modèles monochromes dessinées dans `MenuBarIconRenderer`, comme `ring`. Avec « Icône colorée », elles prennent la couleur du thème.
- **Les styles existants** (`pieRing` et `percentage`) restent gratuits.
- **Ne pas renommer les valeurs stockées.** Une valeur inconnue revient à `pieRing`.

### 5.5 Où le choix est rangé

- **Des clés locales à l'appareil, non synchronisées :** `ringTheme`, `wallpaperStyle`, `menuBarIconStyle` (existante) ; pour l'icône, l'état d'iOS fait foi.
- **Choix verrouillés :** si le pack n'est pas (ou plus) débloqué, l'app *affiche* l'élément par défaut, mais garde le choix enregistré. Un remboursement suivi d'un nouvel achat retrouve donc le choix.

## 6. L'interface

### 6.1 iPhone

- **Réglages gagne deux liens,** dans la première section, après Données :
  - **« Apparence » :** sélecteurs du thème de l'anneau, du fond d'écran et de l'icône d'app. Chaque élément du pack porte un cadenas (`lock.fill`) et le libellé « Pack Soutien ». En haut, un aperçu en direct (anneau sur fond) montre l'élément touché, même verrouillé. Toucher un élément verrouillé l'affiche dans l'aperçu, sans l'enregistrer. Un bouton « Débloquer avec le pack Soutien » mène à la page Soutenir. Quitter Apparence sans pack revient à l'élément enregistré.
  - **« Soutenir HydroBar » :**
    - une phrase : « HydroBar est gratuit, sans pub ni abonnement. Le pack Soutien aide à payer l'adhésion Apple et les outils, et débloque des couleurs, des fonds et des icônes. » ;
    - les trois paliers en boutons, avec le prix localisé de `Product.displayPrice`, et la mention « Les trois débloquent la même chose. » ;
    - « Restaurer mes achats ».
  - **Une fois le pack débloqué,** les boutons d'achat cèdent la place à « Merci pour votre soutien ! », avec un cœur. Un ancien acheteur voit « Merci d'avoir acheté HydroBar : le pack Soutien vous est offert. »
- **La mention unique :** une carte calme sur Aujourd'hui (« Vous buvez régulièrement depuis 7 jours. HydroBar est gratuit : si l'app vous aide, vous pouvez la soutenir. ») avec deux boutons, « Découvrir » (ouvre Soutenir) et « Non merci ». Les deux marquent la mention comme vue (`supportNudgeShown = true`).
  - **Conditions :** l'accueil est terminé ; le pack n'est pas débloqué ; `supportNudgeShown == false` ; la carte « Pourquoi » n'est pas affichée ; et l'utilisateur a au moins 7 jours réguliers (`streakStatus.totalRegularDays >= 7`), ou, si la série est masquée, au moins 7 jours avec une prise.
  - **Elle s'affiche à la place de** la bannière des verres habituels, comme la carte « Pourquoi ».
  - **Elle ne s'affiche jamais** sur Mac ni dans le DMG.

### 6.2 Mac

- **Général › Barre de menus :** le sélecteur de style gagne `drop` et `gauge`, et un nouveau sélecteur « Couleurs » propose les thèmes. Les éléments du pack portent un cadenas. Sur App Store, choisir un élément verrouillé affiche une ligne « Pack Soutien : à débloquer dans Soutenir » et ne l'enregistre pas. Dans le DMG, tout est libre.
- **Nouvel onglet « Soutenir »** (`SettingsTab.support`, icône `heart`). Il reprend le contenu iPhone en version Mac App Store. Dans le DMG, il montre la phrase de soutien, « Soutenir sur GitHub Sponsors » et « Acheter sur le Mac App Store » (`https://apps.apple.com/app/id6822246305`), sans achat intégré.

## 7. Architecture

- **Core (pur Foundation)**, tout testé :
  - `RingTheme`, avec ses palettes et `isFree` ;
  - `WallpaperStyle` ;
  - `SupportPack`, qui contient :
    - les identifiants produits ;
    - `paidEraEnd` ;
    - `isLegacyBuyer(originalPurchaseDate:paidEraEnd:isProduction:)` ;
    - `isUnlocked(flavour:hasPurchase:isLegacy:)` ;
    - `effectiveTheme(stored:unlocked:)` et ses équivalents pour le fond et le style de barre de menus ;
  - `SupportNudge.isDue(…)`.
- **Shared :** `SupportStore`, un `@MainActor ObservableObject` qui seul importe StoreKit.
  - Il expose `products`, `isUnlocked`, `isLegacyBuyer`, `purchase(_:)`, `restore()` et `state`.
  - Il démarre `Transaction.updates` au lancement.
  - Il est injecté comme `environmentObject` sur iPhone et Mac.
  - La version (`flavour`) vient de `#if APP_STORE` sur Mac, et vaut `.appStore` sur iOS.
- **UI :** sur iPhone et dans le widget, `RingColors`, l'environnement `\.ringColors`, le modificateur `.ringTheme(_:)` et la conversion `Color(ringHex:)` vivent dans HydroBarBrand (`RingPaletteEnvironment.swift`). `WaterRingView` lit `@Environment(\.ringColors)` ; les écrans racine appliquent `.ringTheme(manager.effectiveRingTheme)`. Sur Mac, qui ne compile pas HydroBarBrand, `Theme.ringColors(_:)` et `Theme.NS.ringColors(_:)` (HydroBarUI) donnent les couleurs SwiftUI et AppKit.
- **Widget :** `HydrationSnapshot.ringTheme`, écrit par `HydrationManager` avec le thème effectif, et lu par le widget pour injecter la palette.
- **Aucune donnée ne sort de l'appareil :** StoreKit est géré par Apple. Les étiquettes de confidentialité restent « Données non collectées ».

## 8. Tests et recette

- **Tests unitaires :**
  - les règles de Core : ancien acheteur avec date nil, avant et après ; règles de déblocage par version ; thème effectif quand c'est verrouillé ; conditions de la mention ;
  - le décodage d'un ancien `HydrationSnapshot` sans `ringTheme` ;
  - les palettes : chaque thème a quatre couleurs distinctes, et `goal` diffère de `water`.
- **Fichier `HydroBar.storekit`**, à la racine du dossier `src/HydroBar`, avec les trois produits. Il est indiqué dans `docs/TESTFLIGHT_IOS.md`, avec la façon de l'attacher au schéma pour tester l'achat au simulateur.
- **Arguments de lancement Debug :**
  - `-HBSupport locked|unlocked|legacy` force l'état ;
  - `-HBScreen appearance|support` ouvre la page correspondante ;
  - `-HBSupportNudge YES` force l'affichage de la carte.
- **Recette sur appareil**, ajoutée à `docs/TESTFLIGHT_IOS.md` : achat en bac à sable, restauration, Partage familial, remboursement en bac à sable, changement d'icône, widget coloré, barre de menus du Mac.

## 9. Démarches pour Antoine (hors code)

1. **App Store Connect :** créer les trois achats intégrés non consommables, avec Partage familial, une capture d'écran de revue et une description.
2. **Au lancement de l'iPhone :** choisir le jour J, régler `SupportPack.paidEraEnd = J` dans le build soumis avant J, programmer le passage de la fiche à 0 € pour J, et mettre à jour le README (« gratuit, avec un pack Soutien optionnel »).
3. **Ouvrir GitHub Sponsors** pour `aedhx` (idée B-45 du backlog) avant de publier un DMG qui y renvoie.
4. **Vérifier l'inscription au programme Small Business d'Apple** (15 % de commission).

## 10. Hors périmètre

- Les icônes d'app Mac (le Dock), le fond de l'app Mac et les thèmes du widget autres que l'anneau.
- La synchronisation des choix d'apparence entre appareils.
- Tout abonnement, tout « HydroBar+ » fonctionnel, la publicité.
- La fusion avec la pile damselfish (personnalisation, sensations) : à leur rebase, `WaterRingView`, la vue du verre et les Réglages devront remplacer `Brand.water`, `Brand.waterLight`, `Brand.goal`, `Brand.goalLight` (et les tours 2) par `ring.water`, `ring.waterLight`, `ring.goal`, etc., lus via `@Environment(\.ringColors) private var ring`, et accueillir les nouvelles entrées. La valeur par défaut est identique à `Brand` : le changement est sans effet pour Océan.
