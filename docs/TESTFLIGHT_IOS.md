# Envoyer HydroBar pour iPhone en TestFlight interne

Ce guide liste les étapes manuelles de la phase 1 : elles demandent ton compte Apple
et un vrai iPhone, et ne peuvent pas se faire depuis la CI. Le code, lui, est prêt :
la CI compile l'app iPhone (schéma `HydroBariOS`) à chaque push, et les tests de la
logique partagée tournent sur Mac.

L'app iPhone partage l'identifiant du Mac, `com.adxcool.HydroBar` : c'est un **achat
universel**, une seule fiche App Store Connect pour les deux plateformes.

| Élément | Valeur |
|---|---|
| App | `com.adxcool.HydroBar` (iOS 18.0 minimum, iPhone seul, portrait) |
| Widget | `com.adxcool.HydroBar.HydroBarWidget` |
| App Group | `group.com.adxcool.HydroBar` |
| Version | 1.0 (build 1) |

---

## 1. Ajouter la plateforme iOS à la fiche

App Store Connect › l'app HydroBar › ajouter la plateforme **iOS** à la fiche
existante (achat universel, même bundle `com.adxcool.HydroBar`).

## 2. Vérifier les identifiants et l'App Group

developer.apple.com › Identifiers : vérifier que `com.adxcool.HydroBar` et
`com.adxcool.HydroBar.HydroBarWidget` ont la capacité **App Groups** avec
`group.com.adxcool.HydroBar` (Xcode le fait en signature automatique).

## 3. Remplacer l'icône provisoire

Remplacer `src/HydroBar/HydroBariOS/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`
par l'icône iPhone définitive : 1024 × 1024, sans transparence.

## 4. Archiver et envoyer

Dans Xcode : schéma **HydroBariOS**, destination « Any iOS Device », Product ›
Archive, puis Distribute App › App Store Connect › Upload.

## 5. TestFlight

App Store Connect › TestFlight : ajouter le build au groupe interne. Le questionnaire
de conformité sur le chiffrement n'est pas posé : l'`Info.plist` déclare déjà
`ITSAppUsesNonExemptEncryption` à `false`.

## 6. Fermeture d'App Store Connect pendant les fêtes

App Store Connect ferme pendant les fêtes (≈ 23–27 décembre) : envoyer le build avant.

## 7. Vérifications sur un vrai iPhone

Le simulateur ne couvre pas tout ; à contrôler sur l'appareil :

- **Notifications** : activer les rappels, puis vérifier qu'une bannière de rappel
  apparaît réellement ; tester leurs actions, dont « Autre quantité ».
- **Widgets d'accueil** : petit et moyen s'affichent et se mettent à jour.
- **Widgets d'écran verrouillé** : circulaire, rectangulaire et en ligne s'affichent
  sans le message de remplacement « adopt containerBackground ».
- **Centre de contrôle** : la commande ajoute le premier preset.
- **Prise ajoutée depuis un widget ou le Centre de contrôle**, puis app rouverte : la
  prise apparaît au retour au premier plan (ou au prochain rafraîchissement en
  arrière-plan, pas instantanément).
- **Prise ajoutée depuis un widget juste avant minuit** (vers 23 h 50), app rouverte
  seulement le lendemain matin : la prise compte pour la veille, à l'heure du tap, et
  la journée du jour repart de zéro.
- **Prise par Siri ou Raccourcis** (raccourci « Enregistrer un preset ») : le widget
  d'écran verrouillé se met à jour sans ouvrir l'app.
- **Prise oubliée** : dans le journal du jour, « Ajouter une boisson oubliée… », puis
  « Annuler » : aucune prise n'est ajoutée.
- **Accueil au premier lancement** (désinstaller l'app avant de tester), dans la
  langue de l'iPhone.
- **Export et restauration** des données.
- **Eau** : elle penche dans le bon sens quand on incline le téléphone, se calme au
  repos et ne bouge plus avec Réduire les animations.
- **Retours haptiques** : les tics de « Maintenir » pendant le remplissage.
- **Preset** : la goutte tombe quand on appuie sur une touche.
- **Objectif atteint** : la fête ne se joue qu'une fois par jour.
- **Accueil** : toucher une touche de preset la sélectionne ; le bouton « OK » du
  clavier ferme la saisie ; l'animation de fin se joue.
- **Suppression au balayage** dans le journal du jour : la plaque d'annulation affiche
  « Boisson supprimée · quantité », VoiceOver l'annonce, et « Annuler » rétablit la prise.
- **Boisson oubliée** : les boutons du formulaire ne laissent pas passer le toucher à
  la liste en dessous.
- **Réglages** : la feuille suit un changement de thème du système en direct.
- **Widgets** : rendu en petit, moyen et en mode teinté de l'écran d'accueil ; le
  pourcentage et la quantité du petit widget ne doivent pas paraître serrés.
- **Dynamic Type** au maximum sur Aujourd'hui.
- **Boissons** : « Ajouter une boisson » propose l'eau d'abord, puis les boissons
  visibles et « Toutes… » ; un café de 25 cl affiche « +25 cl · compte 20 cl » et
  l'anneau avance de 20 cl ; une touche réglée sur « Thé » montre son icône ; une
  boisson perso créée, modifiée puis supprimée garde son nom dans le journal passé ;
  la carte « Boissons (30 jours) » apparaît dans les statistiques.
- **Synchro iCloud, avec deux appareils réels sur le même compte** (iPhone et Mac
  signés) :
  - une prise ajoutée sur l'un apparaît sur l'autre (au premier plan sur l'iPhone, à
    l'ouverture du popover sur le Mac) ;
  - suppression croisée, puis « Annuler » sur l'appareil qui a supprimé : la prise
    revient des deux côtés ;
  - mode avion, prises sur les deux appareils, puis retour : les prises s'additionnent ;
  - première synchro avec deux historiques déjà remplis : rien ne se perd, rien ne
    se compte deux fois ; une sauvegarde `avant-synchro-…json` existe dans
    Application Support/HydroBar/Backups ;
  - un rappel affiché sur le Mac disparaît quand on boit sur l'iPhone ;
  - changer l'objectif sur l'un le change sur l'autre ;
  - nouvel iPhone (app désinstallée) : au premier lancement, l'accueil est sauté
    et les réglages du Mac sont là (attente de 3 s au plus) ;
  - déconnexion d'iCloud : « Aucun compte iCloud » dans Réglages › Données, les
    données restent ; connexion à un autre compte : la question « Fusionner / Garder
    séparé » apparaît ;
  - interrupteur coupé puis rallumé : rien ne se perd, rien ne double ;
  - données de HydroBar effacées depuis les réglages iCloud de l'appareil :
    « Données iCloud supprimées · synchro coupée », l'interrupteur est éteint et
    les données de l'appareil restent.
- **Mac App Store (TestFlight Mac)** : la synchro fonctionne alors que l'app n'a pas
  `com.apple.security.network.client` (spec § 8). Si elle ne fonctionne pas dans ce
  build seulement, c'est la première piste.
- **DMG Developer ID** : même vérification de synchro avec la version notarisée.

## Arguments de lancement de débogage

Pour les captures de QA au simulateur, le build Debug (`#if DEBUG`, absent de Release)
accepte ces arguments de `xcrun simctl launch` :

- `-HBScreen today|log|stats|settings|onboarding` : ouvre directement un écran ;
- `-HBTilt <radians>` : fixe l'inclinaison de l'eau, sans gyroscope ;
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N ;
- `-HBLog form|undo` : dans le journal, ouvre le formulaire de boisson oubliée ou
  montre la plaque d'annulation ;
- `-HBStatsAnchor recap|heatmap` : fait défiler les statistiques jusqu'à cette section ;
- `-HBDrinks demo` : remplit le journal de deux semaines de boissons variées (non
  enregistré tant qu'aucune prise n'est ajoutée : simulateur seulement) ;
- `-HBSync off` : force la synchro à l'arrêt ;
- `-HBSyncState uptodate|syncing|noaccount|quotafull|newer|accountchanged|clouddeleted|error|disabled` :
  fige l'état affiché dans Réglages › Données, pour les captures.

## Hors phase 1

Reportés : liens `hydrobar://` sur iPhone, choix de la langue dans l'app (iOS le fait
dans Réglages › HydroBar), raccourcis clavier, pause pendant les appels, Dynamic Type
des vues partagées, tests unitaires sur simulateur iOS. La liste complète est dans la
section 2 de la [spécification](superpowers/specs/2026-12-13-hydrobar-ios-design.md).
