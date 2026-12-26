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

## 3. L'icône

Rien à remplacer : l'icône définitive (goutte sur feutrine orange) est en place. Pour la
refaire, ainsi que celles du pack Soutien et du Mac : `node src/marketing/render-icons.cjs`.

## 4. Archiver et envoyer

`build-appstore.sh` refuse l'archive sans la date `SupportPack.paidEraEnd` ; l'archive iPhone,
faite dans Xcode, n'est pas bloquée : lancer `bash src/scripts/check-paid-era.sh` juste avant.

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
  la carte « Boissons » apparaît dans le tableau de bord.
- **Tableau de bord (page 2)** : glisser d'Aujourd'hui vers le tableau de bord et
  revenir ; le fond d'écran ne bouge pas pendant le geste ; le bouton Statistiques
  fait glisser vers la page 2 ; toucher le contrôle de période ne change pas de page ;
  l'app relancée s'ouvre sur Aujourd'hui ; VoiceOver lit « Page 2 sur 2 » sur les
  points et chaque segment en entier (« 30 derniers jours »).
- **Contrôle de période (iPhone)** : il absorbe les glissements horizontaux pour
  qu'un balayage ne change pas de période par accident. Vérifier que le défilement
  vertical commencé sur ce contrôle fonctionne toujours, aussi avec VoiceOver et
  Contrôle vocal (« Toucher 30 j »).
- **Période et filtres** : la période et les filtres choisis sont retrouvés après
  relance, mais pas sur l'autre appareil ; un filtre « Café » retire l'objectif
  (carte, ligne, vert) ; un filtre qui ne retient rien affiche « Tout afficher » ;
  les moyennes et comparaisons ignorent les jours antérieurs à la première prise ;
  avec Réduire les animations, changer de période ne s'anime pas ; un an de vraies
  données change de période sans saccade ; l'axe du Volume couvre toute la période.
- **Détail d'un jour** : toucher une barre (7 j, 30 j) ou une case du calendrier
  ouvre le jour ; une barre de semaine ou de mois affiche sa bulle sans ouvrir de
  feuille ; ajouter une prise oubliée (heure seulement, jamais après maintenant), la
  supprimer au balayage puis « Annuler » ; l'anneau garde l'objectif de ce jour-là ;
  la prise ajoutée ou supprimée apparaît sur le Mac. Un journal d'une version plus
  récente : ajout et suppression absents, message de lecture seule. Texte très grand
  (accessibilité) : le bouton Terminé passe sous le titre, les lignes s'empilent.
- **Mac, vue Statistiques du popover** (pas de capture au simulateur : l'app Debug
  partage les données de la HydroBar installée) :
  - période (contrôle segmenté petit) et menu Filtres tiennent dans les 320 pt ; le
    menu se referme après chaque coche (`menuActionDismissBehavior` n'existe pas sur
    Mac), les pastilles de filtre se mettent à jour ;
  - cartes Volume et Calendrier lisibles sur 7 j, 30 j, 3 m, 6 m et 1 an ; noms des
    mois sans chevauchement ; survol d'une barre : bulle ;
  - clic sur une barre de jour ou une case : le détail du jour remplace les
    statistiques, « Statistiques » ramène en haut des statistiques ;
  - **détail d'un jour, jamais affiché sur Mac à ce stade** : bouton de suppression au
    survol, menu contextuel « Supprimer l'entrée », ⌘Z rétablit, action VoiceOver
    nommée sur la ligne et lecture seule (journal plus récent) ; prise oubliée
    limitée au jour ;
  - la hauteur du popover suit le contenu (statistiques, détail court, détail
    long) ; avec une barre de défilement toujours visible, les marges restent égales ;
  - apparence claire et sombre.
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
- **Série calme** : la puce passe à « régulier » avec un tic haptique au franchissement
  de 50 % de l'objectif.
- **Carte de jalon** : elle s'ouvre en plein écran après la gerbe de l'anneau, et le
  partage produit une image nette (détail au § 19).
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
- **Carte de jalon** : la phrase de rappel s'affiche sous la carte, mais pas sur l'image
  partagée.

## 8. Santé, Météo et défis (sous-projet 4)

**Étapes manuelles d'Antoine, avant tout build signé** (sinon la signature échoue ;
les builds non signés et la CI ignorent Santé et Météo) :

1. App ID `com.adxcool.HydroBar` (iPhone) : activer **HealthKit**, avec la
   livraison en arrière-plan (*Background Delivery*).
2. Activer **WeatherKit** dans les Capabilities de l'App ID **et** dans l'onglet
   App Services.
3. Régénérer le profil de l'iPhone.
4. App Store Connect › Confidentialité de l'app : **Données non collectées** pour
   Santé et forme (Apple appelle « collectée » une donnée qui quitte l'appareil et
   que le développeur ou un tiers peut consulter ; l'eau et les entraînements
   restent sur l'iPhone, hors iCloud personnel). Même règle que le manifeste
   `PrivacyInfo.xcprivacy`. Localisation approximative : elle ne va qu'à WeatherKit
   d'Apple, sans lien avec l'utilisateur ni stockage chez nous ; relire les
   consignes actuelles d'Apple sur la confidentialité de l'app pour WeatherKit
   avant l'envoi (c'est à vous de le vérifier, ce n'est pas affirmé ici).

**Vérifications sur un vrai iPhone :**

- **Livraison en arrière-plan** : après la fin d'une séance, noter le délai réel
  avant la notification « Après le sport » et avant la plaque (iOS décide ; aucun
  délai garanti), app fermée puis app en arrière-plan.
- **Position en cache en arrière-plan** : l'actualisation en arrière-plan n'utilise
  que la position approximative déjà connue (aucune demande de position). Vérifier
  qu'elle fournit la température sans invite, et qu'elle échoue en silence sans
  position connue.
- **Capacités** : HealthKit et la livraison en arrière-plan sont bien sur l'App ID ;
  le build signé démarre. Le bouton qui ouvre Santé depuis les réglages (lien
  `x-apple-health://`) ouvre bien l'app Santé. Le texte d'aide donne le chemin
  « Santé › photo de profil › Apps › HydroBar ».
- **Écrire dans Santé** : activer, boire 25 cl d'eau puis un café ; dans Santé ›
  Eau, la prise apparaît sous HydroBar (le café pour sa part d'eau seulement).
  Supprimer la prise dans HydroBar : elle disparaît de Santé. Les prises
  d'avant l'activation n'y sont pas. **Retirer** vide tout et éteint ; il attend
  la fin du passage en cours.
- **Éteindre puis rallumer** : le registre des prises écrites est gardé, la date
  d'activation repart à chaque activation. Une prise enregistrée interrupteur éteint
  n'est jamais ajoutée. Supprimer une prise écrite avant la pause retire bien son
  échantillon de Santé.
- **Limite acceptée** : restaurer une prise d'avant l'activation qui n'est plus
  dans le registre ne la réécrit pas dans Santé.
- **Restauration** : restaurer une sauvegarde JSON ; Santé suit sans doublon. Un
  échantillon réécrit avec la même identité et une version égale ou plus basse :
  ignoré ou erreur ? Une suppression par prédicat sur l'identifiant de synchro
  fonctionne.
- **Sport** : une séance de 45 min sur la Watch ou dans Forme ; au retour sur
  Aujourd'hui, la plaque « Séance de 45 min · +40 cl aujourd'hui ? ». Ajouter :
  la mention « dont +40 cl aujourd'hui » sous l'anneau, sur l'iPhone et le Mac ;
  « Retirer » l'enlève. « Non merci » : plus de proposition pour cette séance.
- **Retirer, sur tous les appareils** : « Retirer » (sur l'un ou l'autre) ferme les
  propositions du jour partout, par le marqueur `closed` synchronisé ; plus de plaque
  ni sur l'iPhone ni sur le Mac. Cas limite connu : un « Ajouter » de l'iPhone qui
  croise le marqueur du Mac peut rouvrir le jour (dernier écrit gagne).
- **Une seule porte** : la plaque, l'action « Ajouter » de la notification et
  l'action « Non merci » passent par la même garde (`GoalBonus.isOpen`). Une
  notification de la veille, touchée le lendemain, ne fait rien. La plaque
  revérifie l'heure limite au moment d'accepter.
- **Chaleur** : autorisation de position approximative, plaque au-delà de 28 °C,
  marque Apple Météo et lien légal visibles. Si la marque ne charge pas, un lien
  texte « Météo Apple » vers `weatherkit.apple.com/legal-attribution.html` la
  remplace. Position refusée : message dans Réglages › Objectif adaptatif. Vrais
  appels WeatherKit, invite de position, autorisation des entraînements.
  **Simuler la chaleur** (build Debug, jamais en Release ni App Store) : Chaleur
  allumée dans Réglages › Objectif adaptatif, lancer l'app avec
  `xcrun devicectl device process launch --device <id> com.adxcool.HydroBar -- -HBHeat 31`
  (ou `-HBHeat 33`). La maximale du jour vaut alors 31 °C (+25 cl) ou 33 °C
  (+50 cl), sans WeatherKit ni position et sans rien écrire dans le cache. La plaque
  n'apparaît qu'entre le début des heures actives et deux heures avant leur fin, et
  pas si « Non merci » ou « Retirer » a déjà servi aujourd'hui.
- **Profil médical** (« raison médicale » à l'accueil) : aucune plaque, rappel
  « Suivez l'objectif de votre médecin » dans les réglages.
- **Garde de fin de journée** : aucune proposition dans les deux dernières heures
  actives.
- **Au réveil / Avant de dormir** : notifications au début des heures actives
  (sautée si une prise existe) et 45 min avant la fin (ou 30 / 60) ; le dernier
  rappel régulier est remplacé. Rien si les rappels sont coupés ou en pause.
- **Après le sport** : fin d'une séance, notification « Belle séance de 45 min ·
  buvez 40 cl » (parfois en retard : iOS décide). Avec Sport actif, elle porte
  « Ajouter 40 cl à l'objectif du jour » et « Non merci » en premières actions,
  puis les touches rapides ; en mode gourde, les touches suivent les repères de la
  gourde. Vérifier le nombre d'actions réellement affichées (7) et que
  « Ajouter » relève l'objectif sans ouvrir l'app. Une seule notification par
  séance, même après relance. Une notification déjà livrée quand « Retirer » vient
  du Mac garde son action, qui ne fait alors rien.
- **Défis** : en commencer un dans Réglages › Défis ; la pastille apparaît juste
  sous la légende de l'anneau d'Aujourd'hui (petit anneau des jours validés, nom,
  « Jour 3 sur 7 », chevron), visible sans défiler, sans quitter les réglages, et la
  carte sous l'anneau du popover Mac ; nom long ou grandes tailles de texte : nom et
  état sur deux lignes dans la pastille. VoiceOver lit « Défi …, jours validés : 3 sur 7, jour 4 en cours ». Toucher :
  détail, « Abandonner » avec confirmation. Un jour manqué reste gris, jamais rouge.
  Le lendemain du 7e jour : bilan (pluriels : 0, 1, 2 à 4, 5 jours et plus),
  « Recommencer », « En choisir un autre », « Fermer » ; une réussite affiche
  « Réussi une fois » dans les réglages des deux appareils. La feuille de choix
  n'est pas fermée par l'actualisation de 400 ms. Boutons « Commencer » : titres sur
  une ligne.
- **Défi lancé trop tard** : « Un verre au réveil » lancé après la première heure
  active (ou « Pas de rattrapage le soir » après 18 h sans prise) commence le
  lendemain : carte, détail et popover Mac affichent « Commence demain », Réglages ›
  Défis aussi, sur les deux appareils ; le lendemain, « Jour 1 sur 7 ». Lancé avant,
  il commence le jour même. Abandon : alerte avec « Annuler » et « Abandonner ».
- **Mac (pas de capture : l'app Debug partage les vraies données)** : carte
  Programmes de Réglages › Rappels (réveil, coucher, moment) ; carte Défis de
  Réglages › Hydratation ; carte Défi du popover, dépliée au clic, menu « Choisir
  un défi » quand la suggestion est active ; la carte se met à jour à chaque
  ouverture du popover ; le bilan et ses trois boutons tiennent dans environ 256 pt
  en français, hauteur du popover agrandie ; la mention du bonus à côté de la
  pastille du type de jour (marge de -12) ; confirmation d'abandon présentée en
  feuille.
- **Carte de partage « Ce mois-ci »** : avec un café ou un thé dans le mois, une
  ligne « Eau 80 % · Café 15 % · Thé 5 % » (part comptée, 3 boissons au plus puis
  « Autres », total 100 %), aussi dans l'image partagée ; un mois d'eau seule n'a
  pas de ligne. iPhone et Mac.
- **Synchro** : programmes et défi changés sur un appareil, retrouvés sur l'autre ;
  aucune donnée de Santé ni de météo dans iCloud.

## 9. Personnalisation et retour arrière (sous-projet 5)

Spec : `docs/superpowers/specs/2026-12-15-personnalisation-design.md`. Aucune étape
manuelle côté Apple. À contrôler sur l'iPhone et le Mac :

- **Annuler un ajout** : toucher une touche, puis « Annuler » sur la plaque dans les
  5 s : la prise disparaît du journal, du Mac (synchro) et de Santé. Idem après un
  choix dans le menu d'appui long et après « Maintenir pour ajouter ». VoiceOver
  annonce « Ajouté : … » et laisse 10 s. Aucune plaque après un ajout par le widget,
  une notification ou Raccourcis.
- **Place de la plaque** : elle occupe son propre emplacement, entre le contenu qui
  défile et la rangée de touches, au-dessus des touches. Elle apparaît et disparaît
  sans redimensionnement brusque de la vitre. Elle reste lisible sur l'écran vert
  « objectif atteint ». « Journal du jour (n) » n'est jamais coupé par la rangée de
  touches, y compris sur un petit iPhone.
- **Réinitialiser ma journée** : en bas du Journal du jour, confirmation avec
  « Annuler » ; « Réinitialiser » vide la journée sur l'iPhone et le Mac et retire les
  échantillons de Santé. La plaque « Journée réinitialisée » propose « Annuler », qui
  rend tout, partout (elle peut afficher « · 0 cl » si la journée ne comptait rien).
- **Mode Modifier** : « Modifier Aujourd'hui » en bas de la vitre ; masquer, montrer,
  monter et descendre chaque bloc ; journal masqué : la ligne « Journal du jour »
  reste ; « Disposition » : « Essentiel » ou « Complet » ; « Terminé », ou glisser vers le
  tableau de bord, ferme le mode. L'appui long sur une touche n'ouvre aucun menu en
  mode Modifier, et ouvre toujours le menu des boissons en dehors.
- **VoiceOver en mode Modifier** : activer une touche ouvre son éditeur et n'ajoute
  jamais de boisson.
- **Touches** : en mode Modifier, modifier une touche (quantité, boisson), en ajouter
  jusqu'à 6 (de 4 à 6 touches : une rangée jusqu'à 4, puis 3 + 2 avec 5 touches et
  deux rangées de 3 avec 6), en retirer jusqu'à 3. Toucher « + » ajoute une touche et
  ouvre son éditeur. Retirer une touche quand il y en a 4 ou plus. Saisir une
  quantité dans l'éditeur puis toucher « Terminé » sans passer par « OK » du clavier :
  la quantité est conservée (idem en glissant la feuille vers le bas). Saisir une
  quantité puis « Retirer cette touche » sur une touche qui n'est pas la dernière : les
  autres touches gardent leurs quantités. Le Mac reçoit les touches : popover sur deux rangées,
  Réglages › Hydratation avec « − » et « Ajouter une touche ». Sur le Mac, avec 5 touches,
  taper une quantité dans la 4ᵉ sans Entrée puis « − » sur la 1ʳᵉ : la 5ᵉ garde sa
  quantité (la saisie est enregistrée sur sa touche ou abandonnée, jamais déplacée) ;
  même contrôle dans les Réglages de l'iPhone en balayant une touche. Les notifications
  ne proposent que les 3 premières touches.
- **Boisson du maintien** : choisir Café ; le bouton dit « Maintenir pour ajouter ·
  Café », l'anneau monte de la part comptée, la prise est un café.
- **Widget** : petit (2 boutons) et moyen (4 boutons, ou 3 avec 3 touches) suivent
  les touches de l'app ; un widget déjà posé avant la mise à jour reste en place et
  continue de fonctionner. Écran « Modifier le widget » : les champs sont masqués tant
  que « Touches de l'app » est allumé ; sinon 2 paires (quantité, boisson) sur le
  petit et 4 sur le moyen ; aucun champ sur les widgets de l'écran verrouillé ; les
  quantités sont dans l'unité de l'app ; un champ vide reprend la touche de l'app.
  Sur le moyen, 4 boutons aux libellés longs (+1000 ml, +33,8 oz) ne se tronquent pas
  mal. L'ajout par un bouton configuré arrive dans l'app avec sa boisson ; si la
  boisson a été supprimée, le toucher du widget ajoute de l'eau. Aucune plaque
  « Annuler » après un ajout par le widget.
- **Dynamic Type** (tailles d'accessibilité) : panneau du mode Modifier, éditeur de
  touche, deux rangées de touches, plaque « Annuler ».

## 10. Sensations : eau vivante, haptique, « Cul sec ! » (spec 2026-12-16)

Tout se vérifie sur un vrai iPhone (le simulateur n'a ni capteur ni moteur
haptique ; `-HBHaptics log` y écrit seulement les motifs joués).

- **Eau** : inclinaisons fines suivies dès environ 0,4°, 2 ou 3 rebonds avant
  de se poser, jusqu'à environ 34° ; une secousse fait partir l'eau **à
  l'opposé** du geste (signe à confirmer) et grandit les vagues, qui se
  calment en quelques secondes ; téléphone posé, l'animation s'arrête
  (aucune chaleur après 5 min sur Aujourd'hui, batterie normale).
- **Sentir l'eau** : vibration douce quand l'eau bouge, rien au repos, un
  « toc » quand la vague frappe le bord, jamais en rafale.
- **Versement** : une touche de 15 cl et une de 1 L ne vibrent pas pareil ;
  le menu d'une touche aussi ; « Maintenir pour ajouter » monte en force
  pendant l'appui, avec ses tics, puis verse ; « Ajouter une boisson
  oubliée » verse aussi. Une prise reçue du Mac ou ajoutée par le widget ne
  vibre pas.
- **Moments forts** : objectif atteint (montée puis trois tapes), jour d'un
  défi réussi (double tape, après le versement), « Annuler » sur la plaque
  d'ajout et dans le journal (trois taps qui descendent), « Réinitialiser ma
  journée » confirmé (vidange).
- **Gestes** : tic de sélection en changeant de page, de période et de barre
  dans le tableau de bord, en déplaçant un bloc ou en changeant la boisson
  de « Maintenir » en mode Modifier.
- **Réglages › Vibrations** : « Vibrations » coupé, plus rien ne vibre (tics
  compris) ; « Sentir l'eau » coupé, l'eau ne vibre plus mais le reste oui,
  et il est grisé quand « Vibrations » est coupé. Noter l'effet du réglage
  iOS Sons et vibrations › Vibrations système coupé sur les motifs.
- **« Cul sec ! »** : appui long sur l'anneau (pas en mode Modifier) et ligne
  des Réglages ouvrent le verre ; penché au-delà d'environ 60°, il se vide
  avec des « glou-glou » qui s'accélèrent ; redresser arrête ; posé écran
  vers le ciel, rien ne coule ; à vide : vibration, « Ajouter 25 cl à ma
  journée ? », « Ajouter » compte 25 cl (synchro Mac, Santé) puis « Annuler »
  le retire ; « Remplir » recommence ; ✕ et glissement vers le bas ferment.
  VoiceOver : « Boire une gorgée ». Réduire les animations : eau plate, mais
  pencher boit toujours. Mode économie d'énergie : on boit aussi en penchant ;
  l'anneau, lui, reste calme et Réglages › Apparence le dit sous l'aperçu.
- **Surface du verre au-delà de l'horizontale** : au-delà de 90°, la surface
  se remet à plat au lieu de basculer (corrigé dans la relecture finale) ;
  vérifier qu'elle ne saute pas en buvant vers 100–120°, et qu'en paysage
  (téléphone couché sur le côté) elle ne se remet pas à plat trop brusquement.
- **Points à trancher sur l'appareil** (relecture finale) :
  - un ajout qui atteint l'objectif : le versement et la vibration de
    l'objectif se chevauchent-ils de façon gênante ? (sinon décaler l'objectif
    de la durée du versement) ;
  - marcher avec Aujourd'hui ouvert : l'eau vibre-t-elle sans arrêt ? (réglage
    du seuil de bruit des secousses) ;
  - l'appui long sur l'anneau gêne-t-il le défilement de la vitre ?
  - après une secousse, l'eau se calme en 6 s environ (le simulateur, lent,
    montre 20 s) ;
  - après un appel ou Siri pendant que l'eau vibre ou pendant « Maintenir »,
    la vibration reprend toute seule ;
  - en anglais, l'interrupteur s'appelle « Haptics » mais sa note commence
    par « Vibrations… » : garder ou harmoniser.

## 11. Correctifs de la personnalisation (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-perso-correctifs-design.md`. Aucune
étape manuelle côté Apple. À contrôler sur l'iPhone (et le Mac pour l'ordre des
touches). Le simulateur n'a pas pu valider le glisser-déposer des touches, le
liseré de dépôt, les actions VoiceOver ni le menu du bouton « Maintenir » :
ces points sont à voir **sur l'appareil**.

- **Boisson oubliée** : dans le Journal du jour, « Ajouter une boisson
  oubliée… » ouvre une seule surface (plus de carte dans la carte) ; « Quand »
  et « Quantité » en colonne de gauche, pastilles de date et champ de quantité
  alignés sur le même bord ; marges égales à gauche et à droite ; ni l'heure ni
  « Ajouter » ne touchent le bord. Aux grandes tailles de texte, les libellés
  passent au-dessus des champs. Même contrôle dans le détail d'un jour passé,
  avec la carte de la boisson passée : empilée à partir de « Très très grand »
  (xxLarge), en grille jusqu'à « Très grand » (xLarge), qui est le cas à
  contrôler (rien ne doit déborder ni se couper). Sur le Mac, le
  formulaire du journal n'a pas changé.
- **Réordonner les touches** : en mode Modifier, maintenir une touche puis la
  déposer sur une autre : elle prend sa place, les autres glissent ; la touche
  survolée a un liseré bleu ; un tic confirme. Déposer une touche sur
  elle-même ne change rien (pas d'erreur, pas de tic). La touche « + » en
  pointillés n'accepte aucun dépôt (pas de liseré). Toucher une touche ouvre
  toujours son éditeur. Dans l'éditeur, « Déplacer à gauche » et « Déplacer à
  droite » (grisés en bout de liste) ; le titre « Touche n » suit ; une
  quantité tapée juste avant de déplacer reste sur la bonne touche. Avec 5 ou 6
  touches, « à droite » de la dernière du haut l'envoie en bas. Hors mode
  Modifier, l'appui long ouvre toujours le menu des boissons.
- **VoiceOver** : en mode Modifier, sur une touche, le rotor Actions propose
  « Déplacer à gauche » / « Déplacer à droite » (pas en bout de liste). Deux
  « Déplacer à droite » de suite déplacent la même touche de deux places (le
  focus VoiceOver suit la touche).
- **L'ordre voyage** : après un déplacement, le Mac (popover, menu de la barre,
  raccourcis ⌃⌥1…) montre le nouvel ordre ; le widget dont les champs sont vides (« Touches de
  l'app ») aussi, alors qu'un widget aux champs réglés à la main garde les siens ; les notifications proposent les 3 premières dans le nouvel ordre.
  Toucher un bouton d'une notification reçue **avant** le déplacement : noter
  quelle quantité est ajoutée (celle de la touche qui portait cette place, ou
  celle de la touche d'origine ?).
- **En-tête du mode Modifier** : « Modifier » et la date dessous, sans « … », de
  la plus petite taille de texte à la plus grande (Réglages › Accessibilité ›
  Affichage et taille du texte), en français, puis en allemand et en
  néerlandais à la plus grande taille d'accessibilité (titre « Bearbeiten » / « Bewerken »,
  bouton « Heute bearbeiten » / « Vandaag bewerken » puis « Fertig » / « Klaar » :
  ni le titre ni le bouton d'en-tête ne doivent se tronquer). Aux tailles d'accessibilité, chaque ligne du
  panneau montre le nom en entier, l'interrupteur et les flèches dessous.
- **Pastilles** : toutes les touches ont une pastille (goutte blanche sur un
  disque de la teinte de la boisson, assombrie ; l'eau comprise), de la même
  taille ; touches de même hauteur, flash bleu lisible.
- **Plaque « Annuler »** : faire défiler **jusqu'au bout** du contenu, toucher
  une touche : le contenu remonte avec la plaque, la dernière ligne reste
  entière au-dessus d'elle ; à la disparition de la plaque, le contenu revient
  à la fin avec une animation courte, sans saut. Faire défiler **à mi-hauteur**
  (pas au bout) et recommencer : rien ne bouge, la plaque recouvre le bas, dont
  la dernière rangée s'estompe sur 14 pt au lieu d'être coupée net. Avec
  « Réduire les animations » : mêmes positions, sans animation (contenu qui
  remonte et qui revient). Sur l'écran vert « objectif atteint » aussi.
  Avec 0 à 2 prises aujourd'hui, au bout du défilement, toucher une touche : la
  dernière ligne (la nouvelle ligne du journal comprise) reste visible
  au-dessus de la plaque.
- **Choisir la boisson** : le segment à droite de « Maintenir pour ajouter »
  (pastille de la boisson + chevron) ouvre « Choisir la boisson », la boisson
  actuelle cochée ; choisir Thé donne un retour haptique de sélection (soumis à
  l'interrupteur « Vibrations ») ; le libellé devient « Maintenir pour ajouter
  · Thé » et le maintien ajoute du thé. Toucher ou glisser sur le segment
  n'ajoute jamais rien. Toute la hauteur de 56 pt du bouton répond (appui long
  ou segment, sans zone morte). Pendant un maintien, le segment est inactif.
  Mode Modifier : bouton et segment grisés. VoiceOver : « Choisir la boisson,
  Thé ». Le choix se retrouve dans le panneau du mode Modifier (et
  inversement).
- **Dynamic Type** (tailles d'accessibilité) : segment du maintien, éditeur de
  touche avec les boutons de déplacement, formulaire de boisson oubliée.

## 12. Boissons sous l'anneau, une plaque à la fois (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-boissons-sous-anneau-design.md`. Aucune
étape manuelle côté Apple. iPhone seulement : le Mac (popover, suggestion de
touche comprise) et le widget ne changent pas. VoiceOver, le toucher et le relais
après « Non merci » ne se contrôlent que **sur l'appareil**.

- **Jour d'eau seule** : aucune ligne sous l'anneau, aucun vide ; la pastille du
  défi reste juste sous la légende.
- **Première autre boisson** : choisir Café dans le menu d'une touche (appui
  long) : la ligne « Boissons du jour » apparaît sous la légende en fondu, les
  blocs du dessous glissent ; l'eau d'abord, puis les autres de la plus grande
  part à la plus petite. L'anneau reste bleu.
- **La somme** : les quantités de la ligne s'additionnent à la légende
  « 1,8 L / 2 L » (à un arrondi près) ; un café de 25 cl y compte 0,2 L, comme
  dans le journal (« +0,25 L · compte 0,2 L »).
- **Plafond** : quatre boissons dans la journée, toutes affichées ; cinq ou plus,
  trois boissons puis « Autres » (points de suspension), qui fait la somme du reste.
- **Quatre boissons, taille de texte par défaut** : les noms ne tiennent pas, la
  ligne se réduit aux pastilles et aux quantités. Noter si cela se lit bien sans
  les noms (les pastilles suffisent-elles à reconnaître les boissons ?).
- **Boisson perso supprimée** : consigner une boisson perso aujourd'hui, la
  supprimer dans les réglages, revenir sur Aujourd'hui : la ligne garde une
  pastille et un nom de repli pour cette prise, sans disparaître ni planter.
- **Toucher la ligne** : le Journal du jour s'ouvre ; le refermer ramène à
  Aujourd'hui sans saut.
- **Pendant « Maintenir pour ajouter »** : la légende compte, la ligne ne change
  qu'au relâcher ; rien ne saccade.
- **Dynamic Type** : en taille normale, les noms si la ligne tient, sinon
  pastilles et quantités ; aux tailles d'accessibilité, les segments passent à la
  ligne, rien n'est tronqué ni coupé ; la cible fait au moins la hauteur d'un doigt.
- **VoiceOver** : un seul élément « Boissons du jour », bouton, avec la liste
  (« Eau 1,2 L, Café 0,3 L… ») lue en une fois avec les noms et les quantités, et
  l'indice « Part comptée pour l'objectif. Ouvre le journal du jour. » ;
  double-touche : le journal s'ouvre.
- **Réduire les animations** : la ligne apparaît sans fondu ni glissement.
- **Mode Modifier** : « Boissons du jour » (tasse) en tête des blocs. Sous la
  liste des blocs, les notes (« La ligne du journal reste toujours, pour ouvrir
  le journal complet. » puis « Les boissons du jour n'apparaissent que les jours
  où vous buvez autre chose que de l'eau. ») s'affichent bien **en dessous de la
  liste**. La masquer retire
  la ligne de l'écran sans laisser de vide ; la descendre sous l'aperçu du
  journal la déplace ; « Complet », sous « Disposition », la remet en tête.
  Une disposition enregistrée avant cette version garde ses choix et reçoit la
  ligne **tout en haut**, sous l'anneau, quelle que soit sa disposition.
- **Une plaque à la fois** : lancer
  `xcrun devicectl device process launch --device <id> com.adxcool.HydroBar -- -HBBonus heat -HBSuggestion on` :
  seule la plaque Chaleur est visible ; en bas de la vitre, pas de « Vous ajoutez
  souvent 33 cl… ». Toucher « Non merci » sur la plaque Chaleur : la suggestion
  apparaît en bas de la vitre. Toucher « Non merci » : plus rien. (Ces deux refus
  sont de vrais refus du jour ; « Remplacer » remplacerait vraiment la dernière touche.)
- **Centre de contrôle et de notifications** : avec une suggestion affichée et
  un bonus en attente, tirer le Centre de contrôle ou le Centre de notifications
  puis le refermer : noter si les plaques s'échangent (elles ne devraient pas).
- **Bloc masqué** : masquer « Plaques de bonus » dans le mode Modifier puis
  relancer avec les mêmes arguments : la suggestion s'affiche aussitôt.
- **« Annuler »** : avec la plaque Chaleur à l'écran, toucher une touche : la
  plaque « +25 cl · Annuler » apparaît au-dessus des touches, la plaque Chaleur
  reste à sa place.

## 13. Défis « sans X » et traits des boissons (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-defis-sans-x-design.md`. iPhone **et**
Mac. **Étape Apple avant TestFlight** : dans la console CloudKit (développement),
le type `Drink` doit avoir le champ `traits` (Int64). Il apparaît au premier envoi
d'une boisson marquée depuis un build de développement signé ; sinon, l'ajouter à
la main. Puis **Deploy Schema Changes** vers la production. Sans cela, en
production, **tous** les envois de boissons peuvent échouer (le codec écrit
désormais `traits`, éventuellement vide, sur chaque fiche `Drink`), pas seulement
ceux d'une boisson marquée.
**Mettre tous les appareils à jour (Mac et iPhone) avec ce build AVANT de marquer
une boisson.** Un appareil mis à jour après n'affiche pas les marques posées entre-temps
(la fiche marquée n'a pas changé sur le serveur, elle n'est pas retéléchargée) tant que la
boisson n'est pas modifiée sur un appareil à jour. Et ne pas modifier une boisson marquée
sur un appareil qui n'a pas reçu les marques : l'enregistrement enverrait des traits
vides avec une date plus récente et effacerait la marque partout.

- **Liste des boissons** (iPhone et Mac) : chaque ligne commence par « Compte pour N % », puis les traits :
  Café « Compte pour 80 % · Caféine » ; Thé / Infusion « Compte pour 90 % · Caféine » ;
  Jus « Compte pour 80 % · Sucre » ; Soda « Compte pour 60 % · Sucre » ; Eau et Eau gazeuse
  « Compte pour 100 % » ; Lait et Soupe « Compte pour 90 % » (aucun trait).
- **Éditeur** (iPhone) : « Nouvelle boisson », nom « Bière », section « Contient »
  juste sous le nom, activer « Alcool », enregistrer. La liste affiche « · Alcool ».
  VoiceOver lit « Alcool, interrupteur, activé ». Aux tailles d'accessibilité, les
  libellés restent entiers.
- **Éditeur (Mac)** : la feuille de l'éditeur fait 680 pt de haut ; la section
  « Contient » doit y tenir avec le nom, le symbole, la teinte et le coefficient,
  sans défilement gênant ni bouton coupé.
- **Synchro** : la Bière arrive sur le Mac avec « · Alcool » ; l'ouvrir dans
  l'éditeur Mac : « Alcool » est activé, la feuille montre tout sans couper.
  Désactiver « Alcool » sur le Mac : l'iPhone perd « · Alcool ».
- **Listes de défis** (Réglages › Défis sur l'iPhone, carte Défis de Réglages ›
  Hydratation sur le Mac) : deux groupes, « Votre rythme » (cinq défis, « 5 jours
  réguliers » en dernier) puis « Ce que vous buvez » (Moins de café l'après-midi,
  Café plafonné, Sans soda, Moins de sucre, Sans alcool). Popover Mac, « Choisir un
  défi » : deux sections titrées.
- **Indice de « Sans alcool »** : sans boisson alcoolisée, la ligne « Aucune boisson
  ne contient encore d'alcool : activez « Alcool » en créant ou en modifiant une
  boisson. » s'affiche sous la règle (iPhone, où il faut défiler jusqu'en bas de la
  liste, et carte du Mac) ; elle disparaît dès que la Bière est marquée, et revient
  si on la supprime (archive). Le défi se lance dans les deux cas.
- **Un écart, puis le départ** : boire un Soda, puis lancer « Sans soda » : « Commence
  demain » (carte, détail, popover, réglages, sur les deux appareils). Sans soda bu,
  il commence le jour même, même le soir.
- **Café plafonné** : le plafond compte les prises, pas le volume : deux cafés dans
  la journée, le jour reste « En cours » jusqu'à la fin des heures actives, puis il
  est validé. Un troisième (ou un thé) casse le jour : il passe tout de suite à
  « Non compté », gris, jamais rouge.
- **Un jour perdu est « Non compté » tout de suite** (les 10 défis) : dès que le
  jour ne peut plus être réussi (Soda bu pour « Sans soda », 10 h sans verre au
  réveil, café en premier pour « L'eau d'abord »…), sa pastille passe au gris et le
  détail affiche « Non compté », sans attendre minuit. Aucun rouge, aucun reproche.
- **Ligne de marge** (détail du défi sur iPhone, défi déplié sur Mac, pendant la
  semaine seulement) : « Encore 2 jours de marge » au départ, « Encore 1 jour de
  marge » après un jour non compté, « Plus de marge : chaque jour compte » après
  deux, « 5 jours hors de portée cette semaine » après trois. Absente avant le
  départ (« Commence demain ») et au bilan.
- **Page Défis (iPhone et Mac)** : sur la ligne du défi en cours, « En cours » (ou
  « Commence demain ») et un bouton « Abandonner » ; « Abandonner » demande
  confirmation (« Abandonner ce défi ? », toujours avec « Annuler »). Pendant un défi,
  « Commencer » reste actif sur les autres : il demande « Arrêter « Sans soda » et
  commencer « Sans alcool » ? » puis « Changer de défi » remplace le défi (rien de
  l'essai n'est gardé). Le Mac suit par la synchro. Le pied de liste ne dit plus
  « Abandonnez le défi en cours pour en choisir un autre ».
- **Jour sans prise** : un jour où rien n'est noté n'est pas validé, pour aucun des
  cinq défis.
- **Reclasser une boisson perso** : défi « Sans alcool » en cours avec un jour
  validé ; marquer ensuite la Kombucha « Alcool » : la semaine entière est jugée de
  nouveau, d'après les traits actuels, et les jours où la Kombucha a été bue ne sont
  plus validés. C'est attendu. Retirer la marque les rend.
- **Moins de café l'après-midi (changement)** : marquer la Kombucha (ou une perso)
  « Caféine », en boire à 15 h : le jour n'est pas validé. La règle dit « Ni café, ni
  thé, ni autre boisson caféinée après 14 h… ».
- **Pastille du défi aux grandes tailles** : tailles d'accessibilité
  (`accessibility-medium` et au-delà), jour d'eau seule puis avec une autre boisson :
  la pastille du défi, sous l'anneau, n'est pas cachée sous le panneau des touches
  et reste atteignable en défilant.
- **Sauvegarde** : Réglages › Données › exporter la sauvegarde ; dans le fichier, la
  Bière porte `"traits":4`. Une boisson sans trait n'a pas de champ `traits`.
  Réimporter la sauvegarde (sur un appareil de test, ou après avoir supprimé la
  Bière) : la Bière retrouve « · Alcool ».
- **Version précédente** (si un ancien build TestFlight est installé sur un second
  appareil, facultatif) : lancer « Sans alcool » sur le nouveau ; l'ancien n'affiche
  aucun défi et ne plante pas. Renommer la Bière sur l'ancien : sur le nouveau, elle
  garde « · Alcool » (les traits restent sur le serveur).
- **Plafond de café** : « Café plafonné » compte des prises, pas des boissons : un grand
  café enregistré en deux touches en consomme deux sur les deux permises. Noter si cela
  semble faux à l'usage.

## 14. Demande d'avis App Store (spec 2026-12-17)

La fenêtre d'avis est celle d'Apple : sur un build installé depuis Xcode, elle
s'affiche à chaque appel sans rien publier ; sur TestFlight, elle ne s'affiche
jamais (c'est normal). La recette se fait donc sur un build de développement.

- **Moment** (lancer avec `-HBReview force`, objectif presque atteint) : ajouter
  la prise qui atteint l'objectif. La gerbe et les trois tapes se jouent, la plaque
  « +25 cl · Annuler » reste ; la fenêtre d'avis n'apparaît que 2 secondes après le
  départ de la plaque, jamais pendant.
- **Écran occupé** (un autre jour : la fête ne se joue qu'une fois par jour) : atteindre
  l'objectif, puis ouvrir aussitôt le journal ou les Réglages et les garder ouverts
  plus d'une minute : en revenant, aucune fenêtre. Atteindre l'objectif en
  maintenant une touche : rien tant que le doigt est posé.
- **Règle** (lancer avec `-HBReview log`, console de Xcode ou `devicectl … --console`) :
  à la fête, la console écrit `[review] tooFewGoalDays(n)`, `tooNew`,
  `alreadyAskedThisVersion`, `tooSoon` ou `ask`. Avec moins de 5 jours d'objectif
  atteints dans le journal, pas de fenêtre.
- **Une fois par version** : après un `ask`, relancer et atteindre l'objectif un autre
  jour : `alreadyAskedThisVersion`.
- **Mac** : jamais de demande (choix de la spec § 4).

## 15. Styles de cartes et plaques (spec 2026-12-17)

Lancer avec `-HBCardStyle glass|liquid|solid|outline` pour changer de style sans
passer par les Réglages. Attention : tant que l'app est lancée avec cet argument, choisir un style dans Apparence déplace la coche mais ne change rien à l'écran.

- **Les quatre styles** (Vitre, Liquide, Plein, Contour) : parcourir Aujourd'hui,
  le tableau de bord, le journal, le détail d'un jour, l'accueil, le popover Mac et
  les réglages Mac. Les cartes, plaques et pastilles suivent le style partout ; rien
  ne reste en verre dans un autre style.
- **Réduire la transparence** (réglage du système : Réglages de l'iPhone › Accessibilité › Affichage et taille du texte) : le style passe à Plein, et le pied de page de la page Apparence dit « Réduire la transparence est activé : le style Plein s'applique. ».
- **Liquide** : absent de la liste avant iOS 26 / macOS 26 (simulateur iOS 18 ou
  Mac plus ancien) ; un réglage déjà choisi retombe sur Vitre sans erreur.
- **Réglages › Apparence** (`-HBSettings appearance`) : une vignette par style, la
  coche sur le style actif, le choix s'applique tout de suite. VoiceOver : chaque
  vignette se lit avec son nom et « sélectionné » sur la bonne.
- **Plaques** (objectif adaptatif et suggestion de touche) : le ✕ referme la plaque ;
  glisser vers la gauche aussi (un glissement court ou lent revient en place : 80 pt ou un geste vif) ; un défilement vertical qui commence sur une plaque
  fait toujours défiler la page ; un glissement vers la gauche sur une plaque la refuse sans changer de page, sur iOS 18 comme sur iOS 26. VoiceOver : l'action « Non merci » est proposée.
  La touche visée par la suggestion porte un contour en pointillé, qui disparaît en
  mode Modifier. La plaque Chaleur porte la marque Météo.
- **« Annuler »** : la capsule montre la pastille de la boisson ajoutée (eau comprise),
  le texte, puis « Annuler ». Pour tester le vrai décompte, lancer avec `-HBToday undolate` (`-HBToday undo` fige le filet plein, sans minuteur). Un filet se vide sous la capsule en 5 s (10 s avec
  VoiceOver) ; un nouvel ajout pendant ce temps le relance à plein ; il disparaît
  avec la capsule. Il reste visible avec Réduire les animations.
- **« Cul sec ! »** : la capsule « ajouté / Annuler » du verre suit le style. Le
  bandeau « Données d'une version plus récente » aussi.
- **À regarder de près** : les cartes de chiffres du Mac (KPI) sont maintenant sur
  le verre des cartes de réglages ; la rangée des boissons d'Aujourd'hui aux plus
  grandes tailles de texte (accessibilité) ; le liseré des pastilles de défi et de
  jour dans chaque style.

## 16. Intégration : série calme, raison d'usage et pack Soutien dans Sensations

Points propres à la fusion des deux lignées (la section 7 et « Pack Soutien »
gardent le détail de chaque fonction) :

- **Aujourd'hui** : le bloc « Série » se place avant la pastille de défi, se masque
  et se déplace en mode Modifier ; un agencement déjà enregistré le reçoit avant le
  défi. La question « Pourquoi » et le rappel Soutien sont des plaques : une seule à
  la fois (ordre : bonus d'objectif, raison, suggestion de touche, Soutien), jamais
  en mode Modifier. La note de sécurité s'affiche au-dessus de la capsule « Annuler » (en
  haut de la partie qui défile aux plus grandes tailles de texte) ; tant qu'elle est là,
  les plaques attendent.
- **Carte de jalon** : elle attend que le tableau de bord, les réglages, le journal, le
  verre, la feuille Série, l'éditeur de touche et les feuilles de défi soient fermés ; la
  capsule « Annuler » ne se montre pas tant qu'elle est à l'écran.
- **Tableau de bord** : « Toujours » n'apparaît que s'il y a un récapitulatif mensuel
  ou si la série est affichée ; la carte Série vient dessous.
- **Réglages iPhone** : une seule ligne Apparence (styles de cartes d'abord, puis
  couleur de l'anneau, fond, icône), puis Soutenir HydroBar ; Vibrations et
  « Cul sec ! » restent en place. Couper les vibrations coupe aussi celles de la
  série, de la carte de jalon et du choix de la raison.
- **Couleurs du pack** : l'eau du verre « Cul sec ! », les anneaux du détail d'un jour
  et le widget suivent la couleur choisie ; le fond choisi s'applique au pager, au
  journal, au détail d'un jour et au verre.
- **Synchronisation** : « Afficher la série » et la raison d'usage passent d'un
  appareil à l'autre ; le verrou médical suit la raison reçue.
- **À surveiller** : raison « Actif » (+500 ml à l'accueil) cumulée avec le bonus
  sport adaptatif.

## 17. Accueil « Et aussi », astuces et correctifs de fusion (spec 2026-12-21)

**Correctifs de fusion**

1. Plaque « Qu'est-ce qui vous amène ? » (`-HBResetUsageReason YES -hasCompletedOnboarding YES -HBTodayAnchor reason`) :
   icône, titre, « Un toucher suffit… », cinq choix pleine largeur, ✕, au style de carte choisi
   (Réglages › Apparence). Un choix l'enregistre ; ✕ ou un balayage vers la gauche l'écartent
   pour de bon (comme « Plus tard ») ; VoiceOver lit « Plus tard » sur ✕.
2. Plaque Soutien (`-HBSupportNudge YES -usageReasonAsked YES -HBTodayAnchor support`) :
   « 7 jours avec HydroBar », phrase, « Découvrir » (ouvre Soutenir HydroBar) et ✕ ; les deux,
   comme le balayage, l'écartent pour de bon.
3. Plaque Soutien vue seule sur Aujourd'hui, sur iPhone (le simulateur la masquait derrière la
   suggestion de touche) : c'est bien une `PlateView` au style de carte choisi, avec ✕ et
   balayage vers la gauche pour l'écarter ; la plaque « Pourquoi » se comporte de la même façon.
4. Une seule plaque à la fois, toujours dans l'ordre : bonus d'objectif, raison, suggestion de
   touche, Soutien.
5. Série synchronisée (iPhone et Mac, même compte iCloud) : déclarer une pause sur l'iPhone →
   elle apparaît sur le Mac après synchro ; « Reprendre » sur un appareil → la pause se
   raccourcit ou disparaît sur l'autre (elle ne revient pas). Un jalon fêté sur un appareil
   ne se rejoue pas sur l'autre.
6. Haptique : un jour où la même prise valide le jour du défi et débloque un jalon de série (par
   exemple le premier anneau fermé, défi en cours) → la carte de jalon s'ouvre, aucune double
   tape pendant qu'elle est affichée ; la double tape du défi vient après sa fermeture (environ
   0,6 s), jamais en même temps. Sans jalon, la double tape suit le versement comme avant.

**Page « Et aussi »**

7. iPhone (`-HBScreen onboarding`) : 6 étapes ; l'étape des rappels dit « Étape 5 sur 6 » et
   « Suivant » ; la page « Et aussi » porte « Terminé ». `-HBOnboardingStep 6` ouvre directement
   la page. La page n'a aucun réglage à elle ; « Terminé » enregistre les choix des étapes d'avant,
   dont l'écran Aujourd'hui.
8. Très grand texte (Réglages › Accessibilité › Affichage et taille du texte › Police plus grande,
   au maximum) : les cartes défilent, le pied de page reste en place, rien n'est tronqué.
9. « Envoyer le lien » ouvre la feuille de partage avec `https://apps.apple.com/app/id6822246305`.
10. « Voir les défis » (dernière étape de l'accueil, puis l'astuce Défis sur Aujourd'hui) : depuis
    l'accueil, l'anneau s'envole, l'accueil se ferme et le choix des défis s'ouvre ; depuis
    l'astuce, Aujourd'hui reste en place et le choix s'ouvre ; aucun défi n'est lancé ;
    « Terminé » ferme la feuille.
11. Synchro : `-HBSync off` → la carte « L'autre appareil » ne parle plus de synchro ; sans
    compte iCloud (ou `-HBSyncState noaccount`) → « Connectez-vous à iCloud dans Réglages pour
    synchroniser. »
12. Mac (5 étapes ; premier lancement, ou `-HBOnboardingStep 5` sur un build Debug avec l'accueil
    affiché) : la page tient dans la fenêtre 440 × 400 (zone défilante), aussi en allemand
    (`-AppleLanguages "(de)"`) ; le code QR, scanné avec l'appareil photo de l'iPhone, ouvre la
    fiche App Store ; « Ouvrir dans l'App Store » l'ouvre aussi. VoiceOver ignore le code QR.
13. Siri en français : « Dis Siri, ajoute de l'eau dans HydroBar » ajoute un verre (phrase
    traduite, `AppShortcuts.xcstrings`) ; idem en anglais avec « Add water in HydroBar ».

**Astuces (iPhone)**

14. `-HBTips show` : les trois astuces sous l'anneau, en français puis en anglais
    (`-AppleLanguages "(en)"`) ; « Voir les défis » ouvre la feuille Défis.
15. Sans argument, après `-HBTips reset` une fois : au plus une astuce par jour ; jamais avec une
    plaque, une feuille, le mode Modifier, la capsule « Annuler », une carte de jalon, une note
    de sécurité, ni dans la minute qui suit la fête de l'objectif ; jamais le jour de la demande
    d'avis ou de la mention Soutien.
16. × ferme une astuce pour de bon (vérifier sans `-HBTips show`, qui remontre les astuces fermées).
17. Ajouter un verre depuis le widget, le Centre de contrôle ou Siri → les astuces Widget et
    « Sans ouvrir l'app » ne reviennent plus ; en particulier, un ajout depuis le Centre de
    contrôle consomme à la fois l'astuce Widget et l'astuce Centre de contrôle/Siri ; commencer
    un défi → l'astuce Défis ne revient plus.

## 18. Corrections de l'audit (décembre 2026)

**Avant de commencer : exportez une sauvegarde JSON sur chaque appareil** (« Sauvegarder (JSON)… » :
iPhone, Réglages › Données ; Mac, Réglages › Général). Certains essais touchent à vos données.

Ce qui se vérifie à la main, sur vos appareils. Les tests automatiques ne le couvrent pas, ou
seulement en partie.

### L'essentiel (environ 15 minutes)

1. **Mise à jour.** Installez cette version par-dessus la précédente, iPhone et Mac → même nombre de
   prises, mêmes totaux, même série qu'avant. Si le Mac avait repris deux fois le même ancien
   historique, les journées doublées redeviennent justes, et une copie du journal d'avant,
   `intakeLog.before-dedup.json`, apparaît dans `~/Library/Application Support/HydroBar`. Seuls
   deux totaux d'ancien historique égaux et à moins de 12 heures l'un de l'autre sont réunis ; deux
   montants différents restent tous les deux.
2. **Redémarrage.** Redémarrez l'iPhone et ne le déverrouillez pas pendant quelques minutes (ou
   touchez le widget de l'écran verrouillé), puis déverrouillez et ouvrez HydroBar → toutes les
   prises sont là.
3. **Widget et Siri.** App fermée, touchez deux fois une touche du widget, puis dites « Dis Siri,
   combien j'ai bu dans HydroBar » → la réponse compte les deux verres, et l'anneau du widget ne
   recule pas.
4. **Annuler par Siri.** Supprimez une prise à la main dans l'app, puis dites « Dis Siri, annule la
   dernière boisson dans HydroBar » → Siri nomme la quantité retirée (« Boisson retirée : … »), la
   dernière boisson restante part, aucune ne revient.
5. **Maintenir pour ajouter** (iPhone). Maintenez le bouton, glissez le doigt vers la gauche, puis
   relâchez → ce qui a été versé est noté une seule fois et le versement s'arrête. Notez si
   « Annuler » est proposé et si la page a changé.
6. **Synchronisation honnête.** Ajoutez une prise sur l'iPhone → elle arrive sur le Mac. Puis mode
   avion et « Synchroniser maintenant » → aucune nouvelle heure « À jour » ne s'affiche.
7. **Réinitialiser** (Mac). « Réinitialiser ma journée » → la question s'affiche dans le popover.
   « Annuler » ne change rien ; fermer le popover puis le rouvrir fait disparaître la question ;
   « Réinitialiser » vide la journée et ⌘Z la rend. Essayez aussi la touche Échap pendant la
   question et notez ce qu'elle fait.
8. **Concentration** (iPhone). Dans les réglages de l'iPhone, ajoutez à une Concentration le filtre
   « Rappels HydroBar » avec « Couper les rappels », puis activez-la → aucun rappel, et Réglages ›
   Rappels dit « Un filtre de concentration coupe les rappels. » Concentration terminée → les
   rappels reprennent.
9. **Icône.** Regardez l'icône sur l'écran d'accueil en clair puis en sombre, et dans le Finder sur
   le Mac → la goutte sur feutrine orange, lisible partout. Puis Réglages › Apparence → sous
   « Icône de l'app », « Origine » montre la même icône.

### Le reste, si vous avez le temps

**Données et iCloud**

10. **Journal perdu** (Mac). HydroBar fermé, renommez `intakeLog.json` (dossier du point 1) sans le
    supprimer, puis rouvrez → l'historique revient d'iCloud, sans journée doublée, et l'état passe
    de « Synchronisation… » à « À jour ».
11. **Santé sans doublon.** Il faut une version installée depuis Xcode. Avec « Écrire l'eau dans
    Santé » activé, notez trois verres. Dans Xcode (Devices and Simulators), téléchargez le
    conteneur de l'app, retirez-en `intakeLog.json`, remettez le conteneur, rouvrez l'app → les
    trois verres restent dans Santé, une seule fois chacun, avant et après le retour d'iCloud.
12. **Long historique.** Première synchronisation de plus de 300 prises sur un compte iCloud vide →
    elle se termine, et un second appareil reçoit tout (l'envoi se fait par lots de 200).
13. **Horloge fausse.** Reculez l'horloge du Mac de dix minutes à la main. Changez l'objectif sur
    l'iPhone, attendez qu'il arrive, puis changez-le sur le Mac → la valeur du Mac reste sur les
    deux. Remettez l'heure automatique.
14. **Motif d'usage.** Réglages › Hydratation › « Pourquoi HydroBar » → « Non précisé » sur un
    appareil : l'autre suit.
15. **Calendrier.** Réglages de l'iPhone, Général, Langue et région, Calendrier : bouddhiste →
    l'objectif du jour, la série et les statistiques ne changent pas. Retour au grégorien : toujours
    rien.

**Rappels**

16. **Fuseau.** Avec des rappels prévus, changez le fuseau à la main sur le Mac et sur l'iPhone
    (Date et heure), ou faites l'essai après un vol → le prochain rappel tombe dans la plage active
    à la nouvelle heure, jamais la nuit. Limite connue : après un vol vers l'est, l'iPhone peut
    sauter des rappels tant que l'app n'a pas été ouverte.
17. **Bilan de la semaine** (iPhone). « Bilan de la semaine » activé, une prise notée, app fermée
    depuis la veille, le dernier jour de la semaine, une heure avant la fin de la plage active → une
    notification sans son et sans chiffres : « Votre semaine est prête à être consultée. » Rien
    pendant une pause de la série, des congés, un report des rappels ou un jour sans rappels. Celui
    du Mac, lui, donne des chiffres.
18. **Après le sport.** Réglages › Programmes › « Après le sport », et « Sport » dans Réglages ›
    Objectif adaptatif. Terminez un entraînement d'au moins 20 minutes, plus de deux heures avant la
    fin de la plage active → « Belle séance de … » (parfois avec du retard). « Ajouter … à
    l'objectif du jour » augmente l'objectif, et le total du widget ne baisse pas ; la fois
    suivante, « Non merci » ne change rien.

**Gestes, widgets et raccourcis**

19. **Maintien interrompu.** Pendant un maintien, sans lever le doigt : ouvrez le Centre de
    contrôle, recevez un appel, puis faites défiler avec un second doigt → le versement s'arrête à
    chaque fois, et ce qui a été versé est noté une seule fois. Un long maintien s'arrête à 2 litres.
20. **Bouton du Centre de contrôle.** Changez la première touche ou l'unité → le bouton suit.
21. **Gourde.** En mode gourde, « Gourde finie » depuis une notification, puis « Gourde à ½ » depuis
    la suivante → l'app montre la gourde 2 à moitié. Même chose à cheval sur l'iPhone et le Mac.
22. **Contenance.** Finissez une gourde, puis augmentez la « Contenance » dans les réglages → une
    gourde neuve, vide, tous les niveaux proposés.
23. **Quantité refusée.** Dans Raccourcis, action HydroBar « Ajouter de l'eau » ou « Enregistrer de
    l'eau » avec 6 000 ml → une erreur (« Quantité invalide ou hors limites. »), pas un succès, et
    rien n'est noté.
24. **Objectif par raccourci.** Un jour off qui a son propre objectif, lancez « Définir l'objectif
    quotidien » → « Objectif quotidien fixé à … . Celui d'aujourd'hui est de … . »

**Mac et VoiceOver**

25. Question de réinitialisation en allemand : elle tient dans le popover, sans texte coupé.
26. Clic droit sur l'icône : « Annuler » est grisé quand il n'y a rien à annuler, « Aujourd'hui :
    jour off » est grisé si une Concentration fixe le jour, les autres articles et sous-menus sont
    actifs. « À propos » s'ouvre au premier plan.
27. Deux prises par raccourci à environ une seconde d'écart : la seconde étiquette sous l'icône
    reste affichée jusqu'au bout.
28. En appel depuis plus de 2 minutes, désactivez « Pas pendant les appels » → pas de « Appel
    terminé. Un verre ? ».
29. Activez « Synchroniser avec Focus Mode », entrez en Concentration (attendez 30 secondes), puis
    désactivez le réglage → HydroBar ne se comporte plus comme en Concentration.
30. VoiceOver : « Statistiques » et « Réglages » du popover, les sept jours du widget du Mac et
    l'état de la série sur les widgets de l'iPhone sont lus.
31. À quelques millilitres de l'objectif : 99 % partout (anneau, icône, widgets, Siri) ; 100 % une
    fois l'objectif atteint.
32. Sur le Mac, « Dis Siri, ajoute de l'eau dans HydroBar » → un verre est ajouté.

## 19. Cartes en feutrine et écran « Essentiel » (spec 2026-12-22)

**Installez cette version sur l'iPhone et sur le Mac avant de commencer les essais** (après les
sauvegardes ci-dessous). Une version de test plus ancienne ne connaît pas le réglage « plus de
suggestions d'objectif » : elle l'ignore, et ne le reçoit pas de nouveau après sa mise à jour.
L'essai 0 le renvoie.

**Avant d'installer : exportez une sauvegarde JSON sur chaque appareil** (« Sauvegarder (JSON)… » :
iPhone, Réglages › Données ; Mac, Réglages › Général).

**Faites d'abord les 13 essais marqués ★.** Les autres peuvent attendre. L'ordre : l'iPhone en main,
le simulateur, le Mac, puis VoiceOver et les grands textes.

### L'iPhone et le Mac à jour, synchronisation allumée

0. ★ Sur l'iPhone, Réglages › Hydratation › « Pourquoi HydroBar », choisissez de nouveau « Je suis les
   conseils de mon médecin » (s'il est déjà choisi, passez d'abord par une autre réponse et attendez
   qu'elle s'affiche sur le Mac). Après la synchro, regardez le même réglage sur le Mac → « Non
   précisé », et dessous « Les suggestions d'un objectif plus haut sont coupées… », sans un mot sur le
   médecin. Puis l'inverse : sur l'iPhone, choisissez une autre réponse, attendez la synchro, et
   choisissez l'avis médical sur le Mac → sur l'iPhone, « Non précisé » et la même note ; Réglages ›
   Objectif adaptatif dit que les suggestions sont coupées, sans raison ; Aujourd'hui ne propose aucun
   objectif plus haut. Remettez votre réponse.

### Sur votre iPhone, sans rien d'autre

**Cartes de jalon**

1. ★ Installez cette version par-dessus la précédente, puis ouvrez-la → Aujourd'hui a les mêmes
   blocs, dans le même ordre, et vos prises sont là.
2. ★ Touchez la puce de la série sous l'anneau, puis un médaillon obtenu dans « Jalons » → sa carte
   s'ouvre en plein écran, sans gerbe ni vibration.
3. Regardez les sept vagues → elles suivent vos sept derniers jours, le plus ancien en haut,
   aujourd'hui en bas.
4. ★ Touchez « Partager », puis « Enregistrer l'image » → Photos contient la carte vue à l'écran,
   sans quantité ni phrase sur votre raison. La première fois, iOS demande l'accès à Photos.
5. Touchez « Fermer » → vous revenez à la feuille Série.
6. Rouvrez la carte, puis touchez le fond sombre → elle se ferme aussi.
7. Touchez un médaillon grisé → rien ne se passe.
8. Touchez deux fois très vite un médaillon obtenu → une seule carte, et « Fermer » répond.
9. Carte ouverte, balayez vers le bas → la carte seule se ferme, la feuille Série reste. Un petit
   glissé lent → la carte revient à sa place.
10. Le jour d'un vrai jalon, atteignez-le puis ouvrez aussitôt le journal → la carte attend. Fermez
    le journal → elle s'ouvre environ une seconde après, avec rebond, gerbe et vibration.

**Bilan du mois**

11. ★ Balayez vers le tableau de bord, descendez à « Toujours », puis « Ce mois-ci » → une goutte
    par jour écoulé, sous son jour de la semaine : orange si l'objectif est atteint, bleue remplie à
    la part bue, claire sans prise. Aucun jour à venir.
12. Regardez sous la carte → « Meilleur jour », puis « Partager ». Le meilleur jour n'est pas dans
    l'image.
13. Ajoutez une prise, revenez au bilan et touchez aussitôt « Partager » → le bouton est grisé un
    court instant, puis l'image partagée compte la prise.
14. Maintenez « Maintenir pour ajouter », relâchez, puis balayez vers le tableau de bord → pas
    d'à-coup, et la carte est à jour.

**Écran Aujourd'hui** (notez votre disposition avant : ces essais la changent)

15. ★ Touchez « Modifier Aujourd'hui », puis « Essentiel » sous « Disposition », puis « Terminé » →
    il reste l'anneau, la série, la ligne du journal, les touches, « Maintenir pour ajouter » et
    « Modifier Aujourd'hui ».
16. Rouvrez « Modifier Aujourd'hui » → « Essentiel » est coché. Déplacez un bloc → plus rien n'est
    coché.
17. Touchez « Complet » → dans la liste, tous les blocs sont allumés, « Boissons du jour » en tête.
    Remettez « Essentiel ».
18. ★ Sans défi en cours, commencez-en un (Réglages › Défis) → sa pastille apparaît sur Aujourd'hui.
19. Touchez la pastille pour ouvrir le détail du défi. Sur le Mac, dépliez la carte du défi dans le
    popover, puis « Abandonner » → la feuille de l'iPhone se ferme seule après la synchro.
20. Remettez « Essentiel » sur l'iPhone, puis commencez un défi sur le Mac → l'écran de l'iPhone ne
    change pas. Abandonnez ce défi ensuite.
21. Toujours en « Essentiel », allumez Chaleur ou Sport (Réglages › Objectif adaptatif ; éteignez-le
    d'abord s'il est allumé) → dans « Modifier Aujourd'hui », « Plaques de bonus » est montré.
22. Masquez le bloc « Série », puis éteignez et rallumez « Afficher la série et les jalons »
    (Réglages › Série) → la série revient sur Aujourd'hui.
23. Masquez de nouveau l'un de ces blocs, fermez et rouvrez l'app → il reste masqué.
24. Remettez votre disposition et vos réglages.

**Note de sécurité** (vraies prises : supprimez-les du journal après)

25. ★ Maintenez « Maintenir pour ajouter » jusqu'à 1,1 L (environ 6 secondes) → rien ne s'affiche
    pendant l'appui. Relâchez → « Doucement » apparaît au-dessus des touches.
26. Regardez dessous → « Annuler » est là, à sa place, pendant 5 secondes.
27. Touchez le × de la note, puis ajoutez un verre → elle ne revient pas de la journée.

**Widgets**

28. ★ Fermez l'app (balayez-la hors du sélecteur d'apps). Touchez deux fois une touche du widget,
    attendez quelques minutes, ouvrez l'app → deux prises, à l'heure où vous avez touché le widget.
29. Supprimez l'une des deux, fermez l'app, rouvrez-la → la prise supprimée ne revient pas.
30. ★ Un jour où une plaque de sport ou de chaleur s'affiche, touchez « Ajouter », puis fermez
    l'app → le widget moyen montre l'objectif augmenté. Après minuit, sans ouvrir l'app → il montre
    l'objectif normal.
31. Donnez au samedi et au dimanche un objectif plus bas (Réglages › Hydratation › « Objectif par
    jour de la semaine »). Le lundi matin, sans ouvrir l'app → le widget moyen montre l'objectif du
    lundi. Remettez vos objectifs.

### Au simulateur ou depuis Xcode

**Accueil, sans argument.** Effacez l'app du simulateur avant chaque essai. Ne le faites pas sur
votre iPhone : supprimer l'app y effacerait ses réglages locaux.

32. ★ Ouvrez l'app → six étapes. La quatrième, « Votre écran Aujourd'hui », coche « Essentiel ».
    Allez jusqu'à « Terminé » → Aujourd'hui est en « Essentiel ».
33. À l'étape 4, changez les interrupteurs → la miniature change en direct, et tout tient sans
    défiler sur un iPhone de 6,1 pouces.
34. Allumez tout → « Complet » se coche. Revenez au départ → « Essentiel » se coche.
35. Depuis « Essentiel », allumez seulement « Aperçu du journal » → rien n'est coché, et la
    miniature du dernier choix touché montre votre combinaison.
36. À l'étape 1, choisissez « Je veux juste voir ce que je bois » → l'étape 4 ne propose pas
    « Série ». Avec une autre raison, elle est là.
37. Fermez l'app à l'étape 3, rouvrez-la → l'accueil revient à l'étape 1.
38. Allez jusqu'à « Terminé », fermez l'app, rouvrez-la → l'accueil ne revient pas.
39. Fermez l'app à l'étape 3, notez un verre depuis le widget, rouvrez → l'accueil ne revient pas.
40. Facultatif, sur un iPhone d'essai relié à votre compte iCloud : fermez l'app à l'étape 3 avant
    l'arrivée des données du Mac, attendez la synchro, rouvrez → l'accueil ne revient pas.

**Avec un argument de lancement** (liste plus bas). Terminez d'abord l'accueil, avec une autre
raison que « Je veux juste voir ce que je bois » : elle masque la série, donc les cartes de jalon.

> `-HBMilestone` et `-HBScreen onboarding` : **simulateur seulement**. Sur votre iPhone, « Fermer »
> marquerait le jalon comme obtenu sur tous vos appareils, et « Terminé » pourrait changer votre
> écran Aujourd'hui.

41. `-HBMilestone firstRing`, puis `days7`, `days30`, `days100`, `days365` → le fond couvre tout
    l'écran, la carte rebondit, la gerbe part. Le chiffre (ou l'anneau) et le sourire de la goutte
    sont entiers. « Partager » et « Fermer » sont dessous.
42. `-HBMilestone days7` sur le plus petit iPhone proposé → la carte garde une marge de chaque côté,
    les deux boutons sont entiers.
43. `-HBMilestone days7` avec `-HBDrinks demo` → les vagues ont des hauteurs différentes. App
    effacée, sans `-HBDrinks` → elles sont presque plates.
44. Réduire les animations activé, `-HBMilestone days7` → un simple fondu, ni rebond ni gerbe.
45. `-HBDrinks demo`, puis le bilan du mois → aucun jour n'atteint l'objectif : la ligne « Objectif
    atteint … » est absente, sans trou à sa place.
46. `-HBCards export` avec `-HBDrinks demo` → la console donne un dossier `cards`. Ouvrez-y les
    images : cinq jalons, une semaine vide, le mois, et un mois avec toutes les couleurs de gouttes.
47. En « Complet », `-HBBonus heat -HBSuggestion on` → la plaque Chaleur est visible. Maintenez
    jusqu'à 1,1 L → « Doucement » reste seule, plaques et astuces partent.
48. Touchez le × → la plaque Chaleur revient.
49. App effacée, sans argument : terminez l'accueil, mettez l'objectif à 50 cl (Réglages ›
    Hydratation), puis maintenez jusqu'à 80 cl en un seul appui → « Objectif largement dépassé ».
50. Ajoutez encore 30 cl → « Doucement » prend sa place. Touchez le × → aucune des deux ne revient
    de la journée.

### Sur le Mac

Utilisez la version installée, jamais celle lancée depuis Xcode : elles partagent les mêmes données.

51. ★ Ouvrez le popover, cliquez sur « Statistiques », puis « Ce mois-ci » → la même carte que sur
    l'iPhone : mêmes gouttes, mêmes chiffres une fois la synchro faite, même police.
52. Cliquez sur « Copier l'image », puis dans Aperçu, Fichier › Nouveau à partir du presse-papiers →
    la carte, en 1 080 × 1 350 pixels.
53. Un bonus accepté la veille sur l'iPhone et arrivé sur le Mac, HydroBar quitté : après minuit,
    touchez +50 cl dans le widget → le pourcentage se calcule sur l'objectif normal (25 % pour 2 L).
54. Objectif de 2 L, 1 L le week-end, HydroBar quitté : le lundi matin, touchez +50 cl dans le
    widget → 25 %, et non 50 %.

**Accueil du Mac.** Il ne s'affiche que sans prise ni objectif enregistrés. Créez une session macOS
d'essai, sans compte iCloud, et ouvrez-y HydroBar. Pour repartir de zéro, créez une autre session.

55. Ouvrez HydroBar, puis fermez la fenêtre sans rien changer. Quittez, relancez → l'accueil
    revient.
56. À l'étape des rappels (la quatrième), activez « Activer les rappels » → macOS demande
    l'autorisation, et l'accueil reste à cette étape.
57. Commencez à taper un objectif, cliquez dans une autre app, revenez → l'accueil est toujours là
    et la saisie peut reprendre.
58. ★ Tapez un objectif, puis fermez par le bouton rouge → l'objectif est gardé (Réglages ›
    Hydratation), et l'accueil ne revient pas au lancement suivant.
59. Dans une session neuve, tapez un objectif, puis quittez par ⌘Q → l'objectif est gardé.
60. Dans une session neuve, tapez un objectif et laissez l'accueil ouvert derrière. Changez
    l'objectif dans les Réglages, puis quittez → la valeur des Réglages reste.

### VoiceOver et grands textes, sur l'iPhone

Une note de sécurité fermée par × ne revient que le lendemain : faites les essais 65 à 67 et 71 un
autre jour que l'essai 27. Entre deux essais, supprimez les prises sans toucher au ×.

**VoiceOver**

61. Ouvrez une carte depuis la feuille Série → VoiceOver se place sur la carte et lit d'un bloc le
    titre et la phrase. Ensuite viennent « Partager » et « Fermer », rien de ce qui est dessous.
62. Faites le geste d'échappement (un Z à deux doigts) → seule la carte se ferme, et VoiceOver
    revient sur le médaillon.
63. Allez sur le bilan du mois → VoiceOver lit le mois, la moyenne et, s'il y en a, les jours à
    l'objectif.
64. Ouvrez « Modifier Aujourd'hui » → « Essentiel » et « Complet » sont lus, celui en vigueur avec
    « sélectionné ».
65. Sur Aujourd'hui, ajoutez assez pour dépasser 1 L en une heure → VoiceOver lit « Ajouté : … »,
    puis la note en entier.
66. Dans le journal, « Ajouter une boisson oubliée… », 1,1 L à l'heure actuelle, puis fermez le
    journal → la note est lue une fois, en entier.
67. Buvez 90 cl, ouvrez « Cul sec ! » (Réglages), videz le verre par « Boire une gorgée », touchez
    « Ajouter », puis fermez → même résultat.
68. En allemand, dans « Modifier Aujourd'hui » → « Protokollvorschau » est lu comme un seul mot.

**Texte au maximum** (Réglages de l'iPhone › Accessibilité › Affichage et taille du texte)

69. Ouvrez une carte de jalon → la phrase et les deux boutons restent visibles.
70. Au simulateur, étape 4 de l'accueil → les deux choix passent l'un sous l'autre, rien n'est
    coupé.
71. Dépassez 1 L en une heure avec les touches de l'app → la note s'affiche en haut de la partie qui
    défile, et l'écran remonte jusqu'à elle.
72. Descendez en bas d'Aujourd'hui, puis faites naître la note par une prise ajoutée sur le Mac →
    l'écran ne remonte pas seul. Notez si le journal bouge sous vos yeux.
73. Regardez « Maintenir pour ajouter » et « Annuler » → « Annuler » n'est jamais coupé.

**Widgets de l'écran d'accueil**

74. ★ Unité en litres, quatre touches dont un café et un lait : posez le widget moyen → les quatre
    quantités se lisent en entier, sans « … », sous l'anneau et la semaine. Touchez-en une → la
    prise est notée.
75. Posez le petit widget avec les mêmes touches, puis passez l'écran d'accueil en teinté → les
    icônes et les quantités restent lisibles (l'unité peut disparaître des touches).
76. Regardez les widgets de l'écran verrouillé, puis le moyen en mode StandBy → rien n'est coupé, et
    ceux de l'écran verrouillé n'ont pas changé de place.

## 20. Rappels qui s'espacent et réglage par appareil (plan 2026-12-22)

**Faites d'abord les 6 essais marqués ★.** Installez la même version sur l'iPhone et sur le Mac, avec
la synchronisation allumée. Sur le Mac, utilisez la version installée, jamais celle lancée depuis
Xcode.

**Pour aller vite** : dans Réglages › Rappels, choisissez « Perso » et 5 minutes. Faites ces essais en
journée, pendant vos heures actives, loin du « Dernier appel », objectif non atteint. Notez vos
réglages avant, remettez-les après, et supprimez du journal les verres d'essai.

### Un appareil à la fois

1. ★ Sur le Mac, Réglages › Rappels, éteignez « Sur ce Mac », puis notez un verre **sur l'iPhone** →
   5 minutes après, l'iPhone sonne, le Mac se tait.
2. Regardez l'iPhone, Réglages › Rappels → « Activer les rappels » et « Sur cet iPhone » sont
   toujours allumés. Sur le Mac, « Activer les rappels » l'est aussi.
3. ★ Rallumez « Sur ce Mac », éteignez « Sur cet iPhone », notez un verre **sur le Mac** → l'inverse :
   le Mac affiche le rappel, l'iPhone se tait.
4. Fermez puis rouvrez l'app de l'iPhone → « Sur cet iPhone » est toujours éteint. Rallumez-le.
5. Éteignez « Activer les rappels » sur l'iPhone → après la synchro, il s'éteint aussi sur le Mac, et
   la ligne « Sur ce Mac » disparaît. Rallumez-le.

### Des rappels qui s'espacent

6. ★ « S'adapter à mon allure » allumé, notez un verre, puis ignorez les rappels → ils arrivent
   environ 5, 12, 22 et 37 minutes après le verre : l'écart grandit à chaque fois.
7. Notez un verre → le rappel suivant revient 5 minutes après.
8. Éteignez « S'adapter à mon allure », notez un verre et ignorez les rappels → un toutes les
   5 minutes. Rallumez-le.
9. ★ Ignorez trois rappels, touchez « Suspendre… » › « Pendant 1 heure », puis « Reprendre » → rien
   ne sonne tout de suite, le rappel suivant arrive 5 minutes après « Reprendre ».

### Les textes de l'iPhone

10. ★ Fermez l'app (balayez-la hors du sélecteur d'apps), notez un verre depuis le widget et attendez
    le rappel suivant → il ne cite ni quantité ni heure.
11. Lisez trois ou quatre rappels de suite sur l'iPhone, en notant un verre après certains (un verre à
    la fois, sans pause) → jamais deux fois le même texte à la suite.
12. Regardez un rappel du Mac → il donne toujours vos quantités.

### La fin d'un appel, sur le Mac

« Pas pendant les appels » allumé (Réglages › Rappels). Un enregistrement dans Dictaphone compte comme
un appel dès qu'il dure plus de 2 minutes. L'iPhone, lui, continue de sonner : regardez le Mac seul.

13. ★ Notez un verre, lancez aussitôt l'enregistrement et arrêtez-le après 6 minutes → aucun rappel
    pendant. Une à deux minutes après l'arrêt : « Appel terminé. Un verre ? », puis aucun autre
    rappel pendant 20 minutes.
14. Notez un verre, enregistrez aussitôt pendant 3 minutes, puis arrêtez → pas de « Appel terminé ».
    Le rappel ordinaire arrive 5 minutes après le verre.
15. Refaites l'essai 13, mais verrouillez l'écran (⌃⌘Q) juste après l'arrêt et attendez qu'il
    s'éteigne, dans la minute. Revenez 2 minutes plus tard → pas de « Appel terminé », et un rappel
    ordinaire arrive environ 12 minutes après le verre. Si l'écran reste allumé, l'essai ne compte
    pas.

## Arguments de lancement de débogage

Pour les captures de QA au simulateur, le build Debug (`#if DEBUG`, absent de Release)
accepte ces arguments de `xcrun simctl launch` :

- `-HBScreen today|log|stats|settings|streak|pause|appearance|support|onboarding` : ouvre
  directement un écran (`stats` : la page du tableau de bord ; `streak` : la feuille de la série ; `pause` : la même, sur le formulaire de pause ;
  `appearance`, `support` : la page des Réglages) ;
- `-HBPage dashboard` : ouvre l'app sur la page du tableau de bord ;
- `-HBDashboard "period=quarter;drinks=coffee,tea;days=weekdays"` : impose la
  requête du tableau de bord (`period` : `week|month|quarter|half|year` ; `days` :
  `all|weekdays|weekend` ou des numéros, 1 = dimanche) ;
- `-HBDayDetail -N` : ouvre le détail du jour d'il y a N jours ;
- `-HBTilt <radians>` : fixe l'inclinaison de l'eau, sans gyroscope ;
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (iPhone : 1 à 6, 4 = « Votre écran
  Aujourd'hui » ; Mac : 1 à 5 ; la dernière est « Et aussi ») ;
- `-HBTips show|reset` : `show` affiche les trois astuces d'Aujourd'hui ensemble, hors règles et
  hors fréquence (TipKit remontre alors aussi les astuces fermées) ; `reset` efface la mémoire de
  TipKit au lancement (astuces vues, fermées, fréquence) ;
- `-HBUsageReason forget|habit|active|medical|track` : présélectionne une raison
  dans l'accueil ;
- `-HBResetUsageReason YES` : efface la raison et `usageReasonAsked` enregistrées au
  lancement, pour rejouer la carte ;
- `-HBMilestone firstRing|days7|days30|days100|days365` : affiche directement la carte du jalon,
  en plein écran. Simulateur seulement : « Fermer » marque le jalon comme obtenu, et cela se
  synchronise ;
- `-HBCards export` : écrit les cartes de partage en PNG dans `Documents/cards` de l'app et donne
  le dossier dans la console (§ 19) ;
- `-HBLog form|undo|reset` : dans le journal, ouvre le formulaire de boisson oubliée,
  montre la plaque d'annulation ou la confirmation de « Réinitialiser ma journée » ;
- `-HBToday undo|undolate|edit|editkey` : sur Aujourd'hui, `undo` montre la plaque « Annuler »
  sur la dernière prise du jour, `undolate` la propose 2 s après le lancement (le
  contenu remonte avec elle si l'on était au bout), `edit` ouvre le mode Modifier,
  `editkey` ouvre le mode Modifier avec l'éditeur de la première touche ;
- `-HBStatsAnchor calendar|always` : fait défiler le tableau de bord jusqu'au calendrier ou à « Toujours » ;
- `-HBDrinks demo|year` : remplit le journal de deux semaines (ou d'un an) de boissons variées (non
  enregistré tant qu'aucune prise n'est ajoutée : simulateur seulement) ;
- `-HBDrinks shots` : l'année de `year` (série de 14 jours, record 47, 335 jours réguliers), mais aujourd'hui compte 5 à 6 prises « rondes » dans l'unité (`-selectedUnit`), la dernière 25 min avant `-HBDrinksAt HH:mm` (sinon maintenant), un total fixe de 75 % de l'objectif ; avec `-HBDrinksAt`, l'app prend aussi cette heure pour « maintenant » à l'écran (`displayedNow`, jamais après l'heure réelle) : repère d'allure de l'anneau, « Dans les temps » / « … de retard » et heure proposée par le formulaire de boisson oubliée suivent l'heure figée de la barre d'état des captures (11:20, `capture-ios.sh`) ; règle aussi l'objectif (2 L ou 64 oz) et les touches (200/500/750 ml ou 8/16/24 oz) du simulateur (captures App Store) ; ces deux réglages sont écrits dans les préférences du simulateur et y restent après le lancement, mais le journal de démonstration, lui, n'est jamais écrit. `year` règle aussi l'objectif et les touches, avec le même objectif toute l'année ;
- `-HBSync off` : force la synchro à l'arrêt ;
- `-HBHaptics log` : écrit chaque motif haptique joué dans la console (`[haptics] …`), simulateur compris ;
- `-HBReview force|log` : `force` demande l'avis après chaque fête, sans la règle ni
  enregistrement ; `log` écrit la décision de la règle (`[review] …`) ;
- `-HBWaveEnergy <0…1>` : l'eau de l'anneau démarre agitée (vagues hautes) ;
- `-HBRing <0…2>` : impose une progression à l'anneau d'Aujourd'hui, seul (les chiffres dessous ne bougent pas ; 1.3 : second tour) ;
- `-HBGlass on` : ouvre le verre « Cul sec ! » au lancement ;
- `-HBGlassTilt <degrés>` : impose une bascule au verre (par exemple 90 : il se vide en 4 s).
- `-HBSyncState uptodate|syncing|noaccount|quotafull|newer|accountchanged|clouddeleted|error|disabled` :
  fige l'état affiché dans Réglages › Données, pour les captures ;
- `-HBBonus workout|heat` : montre la plaque d'objectif adaptatif (séance de 45 min,
  ou 31 °C) ;
- `-HBSuggestion on` : propose « 33 cl d'eau » à la place de la dernière touche
  (bannière « En faire un preset ? ») tant qu'il n'est pas refusé ; avec
  `-HBBonus heat`, une seule des deux plaques s'affiche à la fois (§ 12). Le refus
  s'enregistre comme un vrai (clé synchronisée `dismissedPresetSuggestions`) ;
- `-HBHeat <°C>` (par exemple `31`, `33` ou `33.5`) : remplace la maximale du jour
  lue par WeatherKit (plaque Chaleur réelle : 28 à 31 °C → +25 cl, 32 °C et plus →
  +50 cl), sans position ni cache ; avec Chaleur allumée. Sur un vrai iPhone :
  `xcrun devicectl device process launch --device <id> com.adxcool.HydroBar -- -HBHeat 31`
  (voir § 8) ;
- `-HBSettings health|adaptive|programs|challenges|knowledge|appearance|hydration` : ouvre une page de réglages : une page Santé, `knowledge` pour Comprendre, `appearance` pour Apparence, `hydration` pour Hydratation (avec `-HBScreen settings`) ;
- `-HBKnowledge all|needs,sport…` : fiches « Comprendre » dépliées ; `-HBKnowledge goal` : ouvre « D'où vient ce chiffre ? » là où le lien est affiché ;
- `-HBCardStyle glass|liquid|solid|outline` : impose le style des cartes (§ 15) ;
- `-HBTheme glass|felt` : impose le thème, Verre ou Feutrine, quel que soit celui choisi dans Réglages › Apparence : pour essayer le choix lui-même, lancer sans cet argument (`TESTFLIGHT_THEME.md`) ;
- `-HBChallenge <id>:<jour>` (par exemple `wakeGlass:3`, `noAlcohol:3`, `coffeeCap:0`, `noSoda:3`, `lessSugar:3`,
  toujours sous la forme `<id>:<jour>` ; les défis « sans X », § 13) : carte Défi au jour 3, les
  jours précédents validés ; jour 0 (`wakeGlass:0`) : défi prévu, « Commence
  demain » ; `-HBChallenge end:<n>` : bilan avec n jours validés ;
- `-HBChallengeDetail on|large|chooser` : ouvre le détail du défi en cours au lancement (avec `-HBChallenge`), à mi-hauteur ou en grand, ou le choix d'un défi ;
- `-HBHold <ml>` : « Maintenir pour ajouter » part seul et s'arrête à cette quantité, bouton enfoncé ;
- `-HBTodayAnchor log|reason|support|end` : fait défiler Aujourd'hui jusqu'à l'aperçu du journal (`log`), la carte de la raison (`reason`, avec `-HBResetUsageReason YES -hasCompletedOnboarding YES`), la mention Soutien (`support`, avec `-HBSupportNudge YES`) ou jusqu'au bas de la vitre (`end`, environ 28 pt avant le vrai bas : débogage seulement). La carte de la raison et la mention Soutien sont des plaques ponctuelles : une seule à la fois, après une plaque d'objectif adaptatif (§ 12) ;
- Disposition et touches pour les captures : `-todayLayout '<json>'` et
  `-quickPresets '<json>'` ne s'appliquent **pas** au simulateur. Écrire plutôt les
  valeurs (des chaînes JSON) dans le domaine de l'app, puis relancer l'app :
  `xcrun simctl spawn <sim> defaults write com.adxcool.HydroBar todayLayout -string '{"hidden":["holdButton"],"order":["log","bonus","challenge"]}'`
  (le bloc « Série », `streak`, absent d'une telle valeur, revient juste avant `challenge`)
  (de même `quickPresets -string '<json>'` et `holdDrinkID -string coffee`) ;
  les retirer ensuite avec
  `xcrun simctl spawn <sim> defaults delete com.adxcool.HydroBar todayLayout`
  (idem `quickPresets`, `holdDrinkID`) ;
- `-challengeSuggestionShown YES` : sans défi actif, montre la pastille « Choisir un
  défi » sous l'anneau.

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
