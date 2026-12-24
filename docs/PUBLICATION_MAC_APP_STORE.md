# Publier HydroBar sur le Mac App Store

Ce guide part de l'état du dépôt et va jusqu'à la mise en vente. Ce qui est
déjà fait est listé d'abord ; le reste demande ton compte Apple ou un vrai
Mac, et ne peut pas se faire depuis la CI.

HydroBar a deux distributions :

| | Mac App Store | DMG GitHub |
|---|---|---|
| Script | `./src/scripts/build-appstore.sh` | `./src/scripts/build-dmg.sh` |
| Mises à jour | par le Store | bouton « Vérifier les mises à jour » (GitHub) |
| Accès réseau | iCloud seulement (service système) | GitHub et iCloud |
| Synchro Concentration (ancienne) | masquée | disponible |

La différence tient à la condition de compilation `APP_STORE`. La CI compile
les deux variantes à chaque push.

---

## 0. Où on en est (13 octobre 2026)

`./src/scripts/build-appstore.sh` va au bout sur un vrai Mac : archive, vérifications
(sandbox, pas de réseau, pas de vérificateur GitHub) et export de
`build/appstore/export/HydroBar.pkg`, signé pour le Store.

Le seul blocage rencontré est levé : l'identifiant du **widget**
(`com.adxcool.HydroBar.HydroBarWidget`) n'avait pas le groupe d'apps
`group.com.adxcool.HydroBar` sur developer.apple.com, et l'archive s'arrêtait à
la signature (« Provisioning profile … doesn't match the entitlements file's
value for the com.apple.security.application-groups entitlement »). Il se règle
dans Identifiers › l'identifiant du widget › App Groups › Configure, puis
**Save** en haut de la page : sans ce Save, rien n'est appliqué.

Reste, dans l'ordre : § 2.3 (créer la fiche dans App Store Connect), § 5
(envoyer la build avec `UPLOAD=1`), § 3 et § 4 (fiche et captures), § 6
(TestFlight), § 7 (soumettre).

**Quel Xcode.** Le projet compile avec Xcode 16, mais le bouton du Centre de
contrôle et le Liquid Glass ne sont compilés qu'avec le SDK macOS 26. Le paquet
obtenu avec Xcode 16 est valide mais ne les contient pas ; pour la version du
Store, utilise Xcode 26 (le script prévient sinon). La fiche et les notes de
review parlent du bouton du Centre de contrôle.

---

## 0 bis. Synchro iCloud (2.1) : quatre étapes manuelles

Le code de la synchro compile et se teste sans compte (les builds non signés ont
`HBCloudKitEnabled = NO` et ne touchent jamais à iCloud). Mais **tout build signé
depuis Xcode échoue** tant que ces étapes ne sont pas faites, parce que les profils
ne portent ni iCloud ni Push :

1. Sur developer.apple.com › Identifiers › iCloud Containers, créer le conteneur
   `iCloud.com.adxcool.HydroBar`.
2. Dans l'identifiant `com.adxcool.HydroBar`, cocher **iCloud** (CloudKit, avec le
   conteneur ci-dessus) et **Push Notifications**, puis **Save**. Les widgets ne
   changent pas.
3. Régénérer les profils : développement, App Store, et créer un profil
   **Developer ID** pour le DMG. `build-dmg.sh` le prend dans
   `DEVELOPER_ID_PROFILE=chemin/du/profil.provisionprofile`.
4. Avant la sortie : dans la console CloudKit, **Deploy Schema Changes** vers la
   production. Les types `Intake`, `DayGoal`, `Drink` et `Setting` sont créés en
   développement par les premiers envois d'un build de développement. Le champ
   `traits` de `Drink` (défis « sans X ») n'existe qu'après l'envoi d'une boisson
   marquée : en envoyer une (ou l'ajouter à la main, Int64) avant de déployer.
   Tant que ce champ n'est pas déployé en production, **tous** les envois de
   boissons peuvent échouer (le codec écrit `traits`, éventuellement vide, sur chaque
   fiche), pas seulement ceux d'une boisson marquée.

App Privacy (App Store Connect) : les données passent par la base iCloud privée de
l'utilisateur, à laquelle nous n'avons pas accès. « Data Not Collected » devrait
rester juste ; à confirmer avec la définition d'Apple au moment de soumettre.

**Réseau (vérifié le 14 décembre 2026).** La build du Store garde son contrôle
« pas d'accès réseau » : aucune source Apple ne demande
`com.apple.security.network.client` pour CloudKit. La documentation de cet
entitlement parle de connexions vers un serveur ouvertes par l'app elle-même ;
celles d'iCloud (`com.apple.developer.icloud-services`, « Configuring iCloud
services », « Enabling CloudKit in your app ») ne le mentionnent pas. Sur les
forums, l'ingénieur DTS d'Apple explique que la sandbox ouvre l'accès au service
système `com.apple.cloudd` selon la présence du framework CloudKit dans le
binaire (fils 835400, 842234 et 857789 de developer.apple.com/forums) : la
correction proposée y est de lier CloudKit, jamais d'ajouter l'accès réseau.
HydroBar utilise `CKSyncEngine` directement, donc CloudKit est lié. La preuve
définitive reste la recette TestFlight Mac (`docs/TESTFLIGHT_IOS.md` § 7).

## 1. Déjà prêt dans le dépôt

- **Sandbox** pour l'app et le widget. L'accès aux fichiers se limite à ceux
  que tu choisis (export / import). Pas de réseau dans la build App Store.
- **Privacy manifests** (`PrivacyInfo.xcprivacy`) pour l'app et le widget :
  aucun pistage, aucune donnée collectée, UserDefaults déclaré (raisons
  `CA92.1` et `1C8F.1`).
- **Conformité export** : `ITSAppUsesNonExemptEncryption = NO` dans
  Info.plist. App Store Connect ne posera plus la question.
- **Catégorie** Health & Fitness, copyright, équipe de signature `S8YKU5RDHK`
  sur l'app et le widget.
- Les **options de debug** n'existent que dans les builds Debug.
- **Fiches App Store** en 9 langues, un dossier par plateforme :
  `src/fastlane/metadata/` pour le Mac, `src/fastlane/metadata_ios/` pour
  l'iPhone. Chacun contient nom, sous-titre, mots-clés, texte promotionnel,
  description, notes de version, URL de support et de confidentialité.
  Vérification des deux dossiers (longueurs, champs manquants, prix dans le nom,
  le sous-titre ou les mots-clés) : `python3 src/fastlane/check_metadata.py`.
- **Champs partagés** : le nom, le sous-titre, l'URL de confidentialité et les
  catégories appartiennent à l'app, pas à une plateforme. Ils sont identiques
  dans les deux dossiers (le contrôle le vérifie) et ne parlent ni de la barre
  des menus ni de l'iPhone. Les catégories ne sont que dans `metadata/`.
- **Notes pour l'équipe de review** : `src/fastlane/metadata/review_information/notes.txt`.
- **Politique de confidentialité** : [`PRIVACY.md`](../PRIVACY.md), en anglais, publiée
  à `https://hydrobar.adx.cool/privacy/` (`src/website/privacy/index.html` reprend son texte :
  les deux se mettent à jour ensemble). Version française : `PRIVACY.fr.md`.
- **URL marketing** de la fiche : `https://hydrobar.adx.cool/`, la landing
  (`src/website/`, publiée par `./src/scripts/deploy-website.sh`). Une fois l'app en vente,
  colle le lien de la fiche dans `APP_STORE_URL`, en bas de
  `src/website/index.html`, et relance le script.

---

## 2. Compte et identifiants (une fois)

1. **Apple Developer Program** actif (99 $ par an) sur l'équipe `S8YKU5RDHK`.
   Si ton équipe est différente, remplace-la dans Xcode (cible HydroBar et
   cible HydroBarWidgetExtension › Signing & Capabilities) ou passe
   `DEVELOPMENT_TEAM=…` au script.
2. **Identifiants** sur developer.apple.com › Certificates, Identifiers &
   Profiles. Xcode les crée seul avec la signature automatique ; à vérifier :
   - App ID `com.adxcool.HydroBar`, avec la capability **App Groups** ;
   - App ID `com.adxcool.HydroBar.HydroBarWidget`, avec **App Groups** ;
   - App Group `group.com.adxcool.HydroBar`, coché sur les deux App ID.
     Sans lui, le widget ne voit plus les données de l'app.
3. **Fiche dans App Store Connect** › Apps › « + » › Nouvelle app :
   - plateforme **macOS** ;
   - nom : `HydroBar – Water Tracker`. S'il est pris, essaie
     `HydroBar – Hydration`, puis mets à jour `name.txt` dans `src/fastlane/metadata/*/` et
     `src/fastlane/metadata_ios/*/` ;
   - langue principale : **English (U.S.)** ;
   - identifiant de lot : `com.adxcool.HydroBar` ;
   - SKU : `hydrobar-mac`.

---

## 3. Réglages de la fiche dans App Store Connect

| Rubrique | Réponse |
|---|---|
| **Confidentialité de l'app** | « Aucune donnée collectée » (Data Not Collected) |
| **URL de politique de confidentialité** | `https://hydrobar.adx.cool/privacy/` |
| **Classification par âge** | « Aucun » partout → 4+ |
| **Catégories** | Principale : Santé et forme. Secondaire : Productivité |
| **Droits sur le contenu** | Pas de contenu tiers |
| **Prix et disponibilité** | 1,99 € (pays de référence : France ; Apple convertit pour les autres), réglé le 13 octobre 2026. **Ce prix change au lancement de l'iPhone :** la fiche passe alors à 0 € (voir « Passage au gratuit + pack Soutien » plus bas). Une app payante demande que l'accord « Apps payantes » soit actif (Activité › Accords, avec coordonnées bancaires et fiscales). Tous les pays. Le DMG de GitHub reste gratuit ; la fiche du Store n'en parle pas. |
| **Coordonnées pour la review** | Ton nom, e-mail et téléphone, à saisir à la main dans App Store Connect, version **macOS** puis version **iOS** (« Informations utiles à la vérification de l'app »). Jamais dans le dépôt : `check_metadata.py` refuse tout autre fichier que `notes.txt` dans `review_information/`. Pas de compte de démo : l'app n'a pas de connexion |

### Envoyer la fiche texte

**Option A, copier-coller.** Chaque champ est un fichier texte dans
`src/fastlane/metadata/<langue>/` (version macOS) ou
`src/fastlane/metadata_ios/<langue>/` (version iOS). Ajoute d'abord les 8 langues en plus de
l'anglais dans App Store Connect (« Langues de l'app »).

**Option B, fastlane** (plus rapide pour 9 langues) : `./src/scripts/upload-listing.sh` envoie
les textes et les captures **du Mac** dans toutes les langues en une commande. Il ne
touche pas à la fiche de l'iPhone, qui part avec la commande juste après.

```bash
brew install fastlane
# Clé d'API App Store Connect : Utilisateurs et accès › Intégrations › Clés.
# Le fichier .p8 se range dans ~/.appstoreconnect/private_keys/ ; l'identifiant
# de l'émetteur (Issuer ID) est affiché en haut de la page des clés.
ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx ./src/scripts/upload-listing.sh
```

Le script n'envoie pas de build et ne soumet rien : il remplit la fiche de la
version en préparation.

Pour l'iPhone, textes et captures, avec la même clé d'API :

```bash
python3 src/fastlane/check_metadata.py
cd src && fastlane deliver --platform ios --app_version 1.0 \
  --app_identifier com.adxcool.HydroBar \
  --metadata_path fastlane/metadata_ios --screenshots_path fastlane/screenshots_ios \
  --skip_binary_upload --overwrite_screenshots --run_precheck_before_submit false \
  --submit_for_review false --force --api_key_path <clé.json>
```

- `--app_version` est la version de l'app **iPhone** (`MARKETING_VERSION` de la cible
  HydroBariOS, 1.0 aujourd'hui), pas celle du Mac. Sans `--metadata_path`, deliver
  prend `fastlane/metadata`, donc les textes du Mac.
- `<clé.json>` : `key_id`, `issuer_id` et `key` (le contenu du .p8), comme le fichier
  temporaire qu'écrit `upload-listing.sh`. À garder hors du dépôt.
- Notes de version : l'App Store n'en affiche pas pour la première version d'une
  plateforme, et deliver saute alors `metadata_ios/*/release_notes.txt`.
- Notes pour l'équipe de review : deliver envoie aussi `review_information/notes.txt` du
  dossier choisi. Coordonnées de contact : à la main, voir le tableau plus haut.

**Mots-clés trop longs en japonais ou en chinois.** La page de référence d'Apple parle de
100 octets et de termes de plus de deux caractères. Les sept langues à alphabet latin
respectent les deux, et `check_metadata.py` le vérifie. En japonais et en chinois, un
caractère pèse trois octets : les listes vont jusqu'à 100 caractères, les mots les plus
utiles d'abord. Si l'envoi est refusé pour la longueur, remplace `keywords.txt` par le
début de la liste, qui tient en 100 octets :

| Langue | Mac | iPhone |
|---|---|---|
| ja | `水,ウォーター,トラッカー,習慣,水筒,ボトル,摂取量,飲水,目標,通知,毎日` | la même |
| zh-Hans | `补水,打卡,习惯,水分,水杯,饮水量,小组件,目标,追踪,摄入,菜单栏,咖啡,茶` | `补水,打卡,习惯,水分,水杯,饮水量,小组件,目标,追踪,摄入,挑战,咖啡,茶,水瓶` |

---

## 4. Captures d'écran

**Générées par `src/marketing/`** : 15 écrans (7 Mac, 8 iPhone) × 9 langues, dans **deux dossiers** (une seule fiche
App Store, `com.adxcool.HydroBar`, mais deux plateformes à envoyer séparément) :

- Mac, 2880 × 1800 : `src/fastlane/screenshots/<langue>/<n>_<écran>.jpg`, le dossier
  qu'`upload-listing.sh` envoie (`--platform osx`) ;
- iPhone 6,9 pouces, 1320 × 2868 : `src/fastlane/screenshots_ios/<langue>/iphone_<n>_<écran>.jpg`.

Envoi (depuis `src/`, avec la clé d'API comme dans `upload-listing.sh`) :

```bash
# Mac : le script existant (textes + captures Mac, --platform osx)
SKIP_METADATA=1 ./src/scripts/upload-listing.sh
# iPhone, captures seules (textes et captures ensemble : voir § 3)
cd src && fastlane deliver --platform ios --app_identifier com.adxcool.HydroBar \
  --screenshots_path fastlane/screenshots_ios --skip_metadata --skip_binary_upload \
  --overwrite_screenshots --force --api_key_path <clé.json>
```

`--platform` (`ios` ou `osx`), `--screenshots_path`, `--skip_metadata`, `--skip_binary_upload`
et `--overwrite_screenshots` sont des options documentées de `deliver` ; sans
`--platform`, deliver prend `ios` par défaut. Deliver détecte le type d'appareil
d'après la taille de l'image. **Non vérifié** : le comportement exact du second envoi
(la version iOS à préparer dans App Store Connect, éventuellement `--app_version`)
n'a pas été essayé ; à défaut, les images iPhone se glissent à la main dans la version
iOS de la fiche.

| Fichier | Écran | Titre (fr) |
|---|---|---|
| 1_today.jpg | Popover du jour | Buvez assez. Sans y penser. |
| 2_free.jpg | Réglages › Boissons | Gratuit. Sans abonnement. Sans compte. |
| 3_notification.jpg | Notification et ses actions | Un rappel, un clic, c'est noté. |
| 4_days.jpg | Réglages › Rappels : jours de travail et jours off | Jours de travail. Jours off. |
| 5_stats.jpg | Tableau de bord (30 jours), et la carte du mois rendue par l'app | Vos habitudes, d'un coup d'œil. |
| 6_challenges.jpg | Popover, carte du défi dépliée | Des défis qui restent calmes. |
| 7_everywhere.jpg | Menu de l'icône, widget, et une capture de l'iPhone | Sur votre Mac. Et votre iPhone. |
| iphone_1_today.jpg | Aujourd'hui : anneau, rangée des boissons | Buvez assez. Sans y penser. |
| iphone_2_free.jpg | Capture iPhone + popover Mac | Gratuit. Sans abonnement. Sans compte. |
| iphone_3_drinks.jpg | Journal du jour, formulaire d'ajout : choix de la boisson, part d'eau de chaque prise | Tout ce que vous buvez compte. |
| iphone_4_adapt.jpg | Aujourd'hui avec la plaque Sport | Un objectif qui suit votre journée. |
| iphone_5_challenges.jpg | Détail d'un défi en cours | Une habitude de plus, en une semaine. |
| iphone_6_streak.jpg | Feuille Série (14 jours, règle, grâce, pause) | Une série qui pardonne. |
| iphone_7_dashboard.jpg | Tableau de bord (un an de données) | Vos progrès, d'un coup d'œil. |
| iphone_8_everywhere.jpg | Planche dessinée : widgets, Centre de contrôle, Siri | Sans même ouvrir l'app. |

Deux chaînes, dans cet ordre (détail dans
[src/marketing/README.md](../src/marketing/README.md)) :

```bash
# iPhone (simulateur « HydroBar Shots », build Debug), entre 11 h 25 et 23 h 30
src/marketing/store-ios.sh              # les deux lignes suivantes, en une commande
src/marketing/capture-ios.sh            # --only <langue>, --screen <écran>
node src/marketing/render.cjs --ios     # screenshots_ios/<langue>/iphone_<n>_<écran>.jpg
# Mac
node src/marketing/render.cjs           # <n>_<écran>.jpg, 2880 × 1800
```

Toujours dans cet ordre : capture, puis `--ios`, puis Mac (dont les images 5 et 7 montrent
une capture de l'iPhone). Le popover est dessiné
par `popover.js` / `popover.css`, partagés par les deux gabarits (l'écran 2
iPhone l'affiche aussi) : après toute modification du popover, refaire les deux
rendus. Unités : onces en en-US, centilitres pour les langues européennes,
millilitres en pt-BR, ja et zh-Hans.

Pourquoi cette fenêtre : la barre d'état affiche toujours 11:20 (même lecture en 12 h
et en 24 h), le journal du jour se place avant (`-HBDrinksAt 11:20` : dernière prise
25 min avant, première à 7 h 30) et, en Debug, l'app calcule aussi l'allure à 11:20
(`displayedNow` : repère de l'anneau, « Dans les temps », heure du formulaire de
boisson oubliée) ; le popover des écrans iPhone 2 suit la même heure (`clock.txt`).
À 11:20, 75 % se lit « Dans les temps » sur le téléphone comme sur le popover. Mais
l'app ne met rien dans le futur : avant 11 h 20, journal et allure retomberaient sur
l'heure réelle, d'où 11 h 25 ; près de minuit, le jour changerait pendant l'exécution
(une dizaine de minutes), d'où 23 h 30.

Les captures iPhone sont de vraies captures du simulateur ; les images Mac sont
des **recréations fidèles** de l'interface. Règle 2.3 de l'App Store (métadonnées
exactes) : les captures doivent montrer l'app en usage. Il faut donc mettre à
jour les légendes (`captions.json`) et le popover dès que l'interface change,
puis refaire les deux rendus. Si un écran Mac diffère, corrige
`src/marketing/template.html` (ou `popover.js` / `popover.css`) et relance les
rendus : les 9 langues suivent.

Pour remplacer un écran Mac par une vraie capture, utilise une build **Debug** :
clique 5 fois sur le numéro de version dans Réglages › Général, puis
**Generate Fake History Data** dans Réglages › Raccourcis › Debug.

**Reste à faire avant l'envoi**

- Refaire les captures iPhone dans la fenêtre 11 h 25 – 23 h 30 (la barre d'état
  affiche 11:20 et 75 % s'y lit « Dans les temps » ; le script refuse de tourner hors de
  la fenêtre sans `--force`), puis refaire les deux rendus (`--ios`, puis Mac).
- **Porte de sortie (règle 2.3)** : l'écran 2 de l'iPhone et l'écran 6 du Mac disent
  « synchronisé par iCloud ». La build envoyée doit donc livrer la synchro iCloud en
  production : schéma CloudKit déployé en production, champ `traits` des boissons
  compris. Sinon, le texte annonce une fonction absente.
- **Même porte pour les textes** : les deux descriptions, les textes promotionnels et les
  notes de version du Mac annoncent la gratuité, l'iPhone et la synchro iCloud. Ils partent
  le jour J, avec le prix à 0 €, pas avant.
- **Tes propres appareils, au passage à TestFlight ou à l'App Store** : les versions d'essai se
  synchronisent dans la base d'essai d'iCloud, les versions publiées dans la vraie, et l'app ne fait
  pas la différence. Sans rien faire, les prises déjà envoyées à la première ne partiraient jamais
  vers la seconde. Sauvegarde JSON, puis coupe « Synchroniser avec iCloud » sur l'iPhone et sur le
  Mac **avant** de changer de version ; rallume-la sur chacun une fois la version publiée installée.
- Relecture par des locuteurs natifs des 8 langues non françaises : légendes, et textes
  des deux dossiers (`metadata/`, `metadata_ios/`).
- **Notes pour l'équipe de review** : écrites pour les deux apps (`review_information/notes.txt`
  de chaque dossier, en anglais, 4000 octets au plus). À relire si une permission, un
  réglage ou la liste de ce qui se synchronise change.
- **Réglé (règle 5.1.3 ii, pas d'information de santé personnelle dans iCloud)** : la
  réponse « Je suis les conseils de mon médecin » reste sur l'appareil ; l'autre ne reçoit
  qu'une raison vide et « plus de suggestions d'objectif ». HydroBar ne demande plus la raison
  d'une pause. Les notes de l'iPhone et `PRIVACY.md` le disent. Reste la page de
  confidentialité du site, à mettre d'accord avant l'envoi.

**Aperçu social GitHub** : `Resources/v2/social-preview.jpg` (1280 × 640), à
déposer dans Settings › General › Social preview du dépôt.

---

## 5. Construire et envoyer la build

```bash
# Archive, vérifie (sandbox, pas de réseau, pas de vérificateur GitHub)
# et exporte un .pkg :
./src/scripts/build-appstore.sh

# Ou envoie directement sur App Store Connect :
UPLOAD=1 ./src/scripts/build-appstore.sh
```

Le script s'arrête si `SupportPack.paidEraEnd` vaut `nil`. Tant que l'app est payante, dis-le :
`APP_STILL_PAID=1 ./src/scripts/build-appstore.sh`. Pour la version gratuite, renseigne la date
(voir « Passage au gratuit + pack Soutien ») ; n'utilise jamais `APP_STILL_PAID=1` pour elle.

- Chaque envoi demande un **numéro de build nouveau** :
  `BUILD_NUMBER=5 UPLOAD=1 ./src/scripts/build-appstore.sh`. Pense à reporter le numéro
  dans le projet (`CURRENT_PROJECT_VERSION`) après coup.
- Le script utilise le compte connecté dans Xcode (Réglages › Comptes). Sur
  une machine sans Xcode connecté, passe la clé d'API : `ASC_KEY_PATH`,
  `ASC_KEY_ID`, `ASC_ISSUER_ID`.
- L'archive est d'abord signée en développement, et un profil de développement
  ne couvre que des Mac enregistrés sur le compte. Si le script dit que ce Mac
  ne l'est pas, relance avec `REGISTER_DEVICE=1`.
- La build apparaît dans **TestFlight** après le traitement d'Apple, en
  général 10 à 30 minutes.

---

## 6. Tester la build TestFlight avant de soumettre

La build App Store est la première à tourner avec un vrai profil de
distribution. À vérifier sur un Mac propre, ou une session utilisateur neuve :

- [ ] premier lancement : écran d'accueil, puis icône dans la barre de menus ;
- [ ] ajout d'un verre, annulation (⌘Z), journal du jour ;
- [ ] **widget** : il affiche le bon total, et un ajout depuis le widget
      apparaît dans l'app. Ça valide le groupe d'apps ;
- [ ] **notifications** : autorisation demandée à l'activation, boutons
      presets, « Autre quantité… » avec saisie, Pause 1 h, dernier appel ;
- [ ] **appel** : pendant un appel FaceTime ou Zoom, aucun rappel ; un rappel
      une minute après si l'un était dû. Vérifier aussi que de la musique
      dans un casque ne compte pas comme un appel. C'est le point le plus
      incertain dans la sandbox ;
- [ ] **filtre de Concentration** : Réglages Système › Concentration ›
      Filtres › HydroBar, avec pastille et type de journée ;
- [ ] **Raccourcis** : les 6 actions apparaissent et fonctionnent ;
- [ ] **Centre de contrôle** (macOS 26) : le bouton « Add Water » ;
- [ ] **export CSV, sauvegarde et restauration JSON** : les panneaux
      d'enregistrement et d'ouverture fonctionnent dans la sandbox ;
- [ ] **ouverture à la connexion** ;
- [ ] **raccourcis clavier globaux** ;
- [ ] Réglages › Général : « Les mises à jour sont installées par l'App
      Store », sans bouton de vérification ;
- [ ] si la version DMG était installée sur ce Mac : l'historique est-il
      retrouvé ?

---

## 7. Soumettre

Dans App Store Connect, version 2.0 :

1. sélectionne la build ;
2. colle les notes de review (`src/fastlane/metadata/review_information/notes.txt` ;
   `metadata_ios/` pour l'iPhone) si fastlane ne l'a pas fait, et saisis tes coordonnées ;
3. **Ajouter pour vérification**, puis **Soumettre**.

La review prend en général 1 à 3 jours.

### Ce qui pourrait coincer, et pourquoi c'est déjà traité

| Règle | Risque | Réponse |
|---|---|---|
| 2.4.5 | Une app qui se met à jour seule | Vérificateur GitHub absent de la build App Store |
| 2.1 | Une fonction cassée en review | Synchro Concentration (capability manquante) masquée ; le filtre la remplace |
| 5.1.1 | Données personnelles | Rien n'est collecté par nous ; la synchro passe par la base iCloud privée de la personne ; le poids n'est jamais enregistré ; politique publiée |
| 1.4.1 | Conseils de santé | Objectif suggéré présenté comme un point de départ, « pas un avis médical » ; même mention dans la description |
| 2.3 | Fiche fidèle à l'app | iPhone : captures du simulateur, sauf la planche « Sans même ouvrir l'app », dessinée. Mac : recréations fidèles de l'interface (§ 4), à refaire dès qu'elle change. Le bouton du Centre de contrôle est réservé à macOS 26 |
| Micro / caméra | Question du reviewer | Expliqué dans les notes : lecture de l'état « utilisé » uniquement, aucune autorisation demandée |

---

## 8. Après la publication

- **Mises à jour** : incrémente `MARKETING_VERSION` (2.0.1, 2.1…) et
  `CURRENT_PROJECT_VERSION`, mets à jour
  `src/fastlane/metadata/*/release_notes.txt` (et `metadata_ios/` pour l'iPhone), puis
  `UPLOAD=1 ./src/scripts/build-appstore.sh`.
- **DMG GitHub** : `./src/scripts/build-dmg.sh` continue de fonctionner comme avant,
  pour ceux qui préfèrent l'installer hors du Store.
- **Passer du DMG au Store** : les deux versions ont le même identifiant,
  donc le même conteneur sandbox, et la version App Store devrait retrouver
  les données. Mais elles ne sont pas signées pareil (Developer ID ou ad hoc
  d'un côté, Apple de l'autre), et macOS peut alors demander l'accès au
  conteneur, voire le refuser. À vérifier au test TestFlight (§ 6) ; en
  cas de doute, il reste la sauvegarde JSON, à faire avant et à restaurer
  après.

## Passage au gratuit + pack Soutien

À faire au lancement de l'app iPhone (décision du 16 décembre 2026 : l'app devient gratuite,
avec un pack Soutien cosmétique optionnel). Détail dans la
[spécification](superpowers/specs/2026-12-16-pack-soutien-design.md) § 9.

- [ ] **Avant le lancement, App Store Connect :** créer les 3 achats intégrés non
      consommables, avec **Partage familial** activé, une capture d'écran de revue et une
      description pour chacun :
  - `com.adxcool.HydroBar.support.small` à 2,99 € ;
  - `com.adxcool.HydroBar.support.medium` à 4,99 € ;
  - `com.adxcool.HydroBar.support.large` à 9,99 €.
- [ ] **Choisir le jour du lancement, J.** Décidé le 22 décembre 2026 : l'app est gratuite dès
      la sortie, donc J est le jour où l'iPhone sort et où le Mac passe à 0 €.
- [ ] **Avant J, dans la build soumise à l'App Review :** régler `SupportPack.paidEraEnd`
      sur J dans `src/HydroBar/HydroBarCore/SupportPack.swift`. La build doit être validée
      et prête à sortir avant J (l'App Review prend 1 à 3 jours). `build-appstore.sh` refuse
      l'archive sans cette date ; l'archive iPhone, faite dans Xcode, n'est pas bloquée : lancer
      `bash src/scripts/check-paid-era.sh` juste avant.
- [ ] **Programmer dans App Store Connect le passage du prix à 0 € pour J** (Prix et
      disponibilité › changement de prix planifié), et publier la build datée le même jour.
- **Pourquoi cet ordre :** si le prix passe à 0 € avant que la build datée soit en ligne,
  les copies téléchargées gratuitement entre-temps tournent avec `paidEraEnd == nil`. Elles
  comptent comme anciens acheteurs (mis en cache), puis perdent le pack quand la build
  datée arrive : le contraire de la règle « on ne retire jamais le pack ». Avec la date
  déjà dans la build en ligne à J, personne ne reçoit le pack par erreur. Les copies de
  revue, TestFlight et sandbox ne sont jamais anciens acheteurs, quelle que soit la date.
- [ ] **Mettre à jour le README** : prix, « gratuit, avec un pack Soutien optionnel ».
- [ ] **Vérifier l'inscription au programme Small Business d'Apple** (commission de 15 %).
- [ ] **Avant de publier un DMG** qui renvoie vers GitHub Sponsors : ouvrir GitHub Sponsors
      pour `aedhx` (idée B-45 du [backlog](BACKLOG.md)). Les versions App Store n'affichent
      aucun lien de paiement externe (règle 3.1.1).
