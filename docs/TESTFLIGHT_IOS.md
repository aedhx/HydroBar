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
- **Série calme** : la puce passe à « régulier » avec un tic haptique au franchissement
  de 50 % de l'objectif.
- **Médaillon de jalon** : il apparaît après la gerbe de l'anneau, et le partage
  produit une image nette.
- **Pause de série** : une pause « Hier » couvre un jour manqué.
- **Widget** : il montre la série et redevient neutre après minuit.
- **Note de sécurité** : elle apparaît après 1,1 L en moins d'une heure, et ne revient
  pas une fois fermée.
- **Last Call** : la notification ne cite plus de montant.
- **Accueil, étape 1** : VoiceOver annonce « sélectionné » sur la raison choisie ;
  « Passer » remplace « Suivant » tant que rien n'est choisi.
- **Raison `forget` ou `habit`** : « Recommandé pour vous » s'affiche à côté de
  l'interrupteur des rappels, qui reste éteint ; l'autorisation ne se demande qu'au geste.
- **Raison `track`** : la série n'est masquée qu'après « Terminé ». Revenir en arrière
  et changer de raison ne masque rien.
- **Carte d'Aujourd'hui** (iPhone déjà installé) : une raison ou « Plus tard » la fait
  disparaître pour de bon, sans changer aucun réglage ; Dynamic Type au maximum.
  Pour la voir au simulateur : `-HBResetUsageReason YES -hasCompletedOnboarding YES
  -HBTodayAnchor reason` (sans `-usageReasonAsked NO` ni `-usageReason` : un argument
  de lancement masque les lectures pour tout le processus). Pour vérifier que « Plus
  tard » et un tap sur une raison font disparaître la carte, relancer ensuite l'app
  SANS aucun argument qui remplace la raison.
- **Médaillon** : la phrase de rappel s'affiche sous le titre, mais pas sur l'image
  partagée.

## Arguments de lancement de débogage

Pour les captures de QA au simulateur, le build Debug (`#if DEBUG`, absent de Release)
accepte ces arguments de `xcrun simctl launch` :

- `-HBScreen today|log|stats|settings|onboarding` : ouvre directement un écran ;
- `-HBTilt <radians>` : fixe l'inclinaison de l'eau, sans gyroscope ;
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (1 à 4) ;
- `-HBUsageReason forget|habit|active|medical|track` : présélectionne une raison
  dans l'accueil ;
- `-HBTodayAnchor log|reason` : fait défiler Aujourd'hui jusqu'au journal ou jusqu'à
  la carte de la raison (avec `-HBResetUsageReason YES -hasCompletedOnboarding YES`) ;
- `-HBResetUsageReason YES` : efface la raison et `usageReasonAsked` enregistrées au
  lancement, pour rejouer la carte ;
- `-HBLog form|undo` : dans le journal, ouvre le formulaire de boisson oubliée ou
  montre la plaque d'annulation ;
- `-HBStatsAnchor recap|heatmap` : fait défiler les statistiques jusqu'à cette section ;
- `-HBMilestone days30` : affiche directement le médaillon de jalon.

## Pack Soutien

Tout est gratuit ; le pack Soutien débloque seulement du cosmétique (couleurs de l'anneau,
fonds d'écran, icônes d'app, styles de barre de menus sur Mac). Voir la
[spécification](superpowers/specs/2026-12-16-pack-soutien-design.md).

### Tester l'achat au simulateur (StoreKit local)

1. Dans Xcode, ouvrez Product › Scheme › Edit Scheme (schéma `HydroBariOS`).
2. Run › Options › **StoreKit Configuration** : choisissez `src/HydroBar/HydroBar.storekit`.
3. Lancez sur le simulateur : les trois paliers (2,99 / 4,99 / 9,99 €) s'achètent sans
   compte. Debug › StoreKit › Manage Transactions permet de rembourser ou de supprimer un
   achat.

**État par défaut en test :** une copie lancée depuis Xcode, TestFlight ou la sandbox
(comme celle de l'App Review) n'est jamais « ancien acheteur ». Elle s'ouvre donc
verrouillée, avec les trois paliers. Pour voir le remerciement des anciens acheteurs
(« Merci d'avoir acheté HydroBar »), lancez en debug avec `-HBSupport legacy`. Une build
de test plus ancienne a pu enregistrer « ancien acheteur » : il se corrige au lancement
suivant si `AppTransaction` répond ; sinon, réinstallez l'app.

### Arguments de lancement de débogage

- `-HBSupport locked|unlocked|legacy` : force l'état du pack (verrouillé, débloqué,
  ancien acheteur) ;
- `-HBScreen appearance|support` : ouvre la page Apparence ou Soutenir ;
- `-HBSupportNudge YES` : force l'affichage de la carte de mention sur Aujourd'hui (avec
  `-hasCompletedOnboarding YES -usageReasonAsked YES`, sinon la carte « Pourquoi » la
  masque) ; `-HBTodayAnchor support` y fait défiler.

### Recette sur appareil (bac à sable)

- [ ] **Achat de chaque palier** (2,99, 4,99 et 9,99 €) avec un compte testeur en bac à
      sable : « Merci pour votre soutien ! » apparaît, les cadenas disparaissent.
- [ ] **Restauration :** réinstallez l'app, puis « Restaurer mes achats » : le pack revient.
- [ ] **Partage familial :** un membre de la famille a le pack sans acheter.
- [ ] **État de départ :** sans `-HBSupport`, la page Soutenir affiche les cadenas et les
      trois prix (jamais le remerciement d'ancien acheteur en TestFlight ou en sandbox).
- [ ] **Remboursement en bac à sable :** les couleurs reviennent à Océan et le fond à
      Origine. Le choix enregistré est gardé et revient après un nouvel achat. L'icône d'app
      n'est pas changée : elle reste cochée dans Apparence, avec un cadenas.
- [ ] **Changement d'icône :** les quatre icônes alternatives (Nuit, Lagon, Ambre, Corail)
      s'appliquent, l'icône par défaut reste gratuite.
- [ ] **Widget :** il prend la couleur du thème choisi (fond Origine inchangé).
- [ ] **Mention unique :** la carte apparaît une fois après 7 jours réguliers, sans Pourquoi
      affiché, disparaît avec « Découvrir » ou « Non merci », et ne revient jamais.
- [ ] **Mac (App Store) :** l'icône colorée de la barre de menus suit chaque thème, avec les
      styles Goutte et Jauge ; un élément verrouillé affiche « Pack Soutien : à débloquer
      dans Soutenir ». Sur le DMG, tout est libre et l'onglet Soutenir renvoie vers GitHub
      Sponsors et le Mac App Store. **Première build Mac en TestFlight :** vérifiez que les
      prix s'affichent dans Soutenir (StoreKit sans l'entitlement `network.client`).

## Hors phase 1

Reportés : liens `hydrobar://` sur iPhone, choix de la langue dans l'app (iOS le fait
dans Réglages › HydroBar), raccourcis clavier, pause pendant les appels, Dynamic Type
des vues partagées, tests unitaires sur simulateur iOS. La liste complète est dans la
section 2 de la [spécification](superpowers/specs/2026-12-13-hydrobar-ios-design.md).
