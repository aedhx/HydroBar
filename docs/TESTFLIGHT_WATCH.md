# Essayer HydroBar sur une Apple Watch

Il faut une Apple Watch sous watchOS 11 ou plus (Series 6, SE 2, Ultra ou plus récente), jumelée à
votre iPhone. Les textes cités sont ceux de l'app en français, avec des centilitres.

**Vu au simulateur les 23 et 24/12/2026, jamais encore sur une vraie montre.** Montres simulées sous
watchOS 27 : 42 mm, SE 3 de 40 mm et Ultra 3 de 49 mm. La marque de chaque essai :

- ✓ : vu au simulateur, le total vérifié sur la montre et sur l'iPhone (60 essais) ;
- ◐ : vu en partie, le détail est dans « Vu en partie », à la fin (13 essais) ;
- ⌚ : pas vu, à faire sur une vraie montre (30 essais).

Un simulateur ne vibre pas : aucune vibration n'a été vérifiée, même dans un essai marqué ✓.

Chaque ligne donne un geste, puis le résultat attendu après la flèche. Si le résultat est autre,
notez le numéro, le modèle de la montre et ce que vous voyez.

## Les 13 essais à faire en premier

Ils portent une étoile ★ dans la suite. Faites d'abord l'installation (essais 1 et 2) et posez une
complication (essai 57), puis un widget HydroBar sur l'iPhone. L'essai 53 demande une nuit.

- **Essai 6** : le premier lancement montre vos chiffres.
- **Essai 10** : la touche note un verre.
- **Essai 12** : « Annuler » le retire.
- **Essai 17** : la couronne change la quantité.
- **Essai 23** : toucher deux fois note un verre.
- **Essai 36** : l'iPhone verrouillé reçoit le verre.
- **Essai 39** : le bouton d'un rappel, touché au poignet, note le verre.
- **Essais 45 à 49** : trois verres loin de l'iPhone, puis le retour.
- **Essai 50** : le même retour, sans rouvrir l'app de la montre.
- **Essai 53** : le cadran repart de zéro le matin.
- **Essai 62** : la complication suit un ajout.
- **Essai 71** : Siri note un verre.
- **Essai 72** : Siri repousse le rappel de l'iPhone verrouillé.

## Avant la première installation

- **Deux identifiants à créer chez Apple**, dans le compte développeur, seulement avec votre
  accord :
  - `com.adxcool.HydroBar.watchkitapp` : l'app de la montre ;
  - `com.adxcool.HydroBar.watchkitapp.widget` : sa complication.
- **L'App Group** `group.com.adxcool.HydroBar` à cocher sur ces deux identifiants. Sans lui, l'app
  et sa complication ne partagent rien.
- Xcode les crée lui-même à la première construction **signée**. Ne lancez donc pas de construction
  signée de cette branche, même pour l'iPhone seul, avant d'avoir décidé.
- **Sauvegarde** : sur l'iPhone, Réglages › Données › « Sauvegarder (JSON)… ».
- **Cette branche est en retard sur `aedhx/ios-integration`.** L'installer peut remettre sur
  l'iPhone une version plus ancienne. Le mieux est d'essayer après la fusion.

## Installation

1. ⌚ Branchez l'iPhone au Mac. Dans Xcode, schéma **HydroBariOS**, choisissez votre iPhone, puis
   lancez → HydroBar s'ouvre sur l'iPhone, avec vos prises et vos réglages.
2. ⌚ Sur l'iPhone, ouvrez l'app Watch, puis touchez « Installer » à côté de HydroBar si l'app n'y
   est pas déjà → l'icône HydroBar apparaît sur la montre.

## Premier lancement

Les essais 3 à 5 demandent un iPhone où HydroBar n'a jamais servi, sans données HydroBar dans
iCloud. Sinon, passez à l'essai 6 : ne supprimez pas HydroBar de votre iPhone pour les faire.

3. ◐ Sans toucher à l'accueil de l'iPhone, dites à la montre « Dis Siri, ajoute de l'eau dans
   HydroBar » → « Ouvrez HydroBar sur votre iPhone pour commencer. » Rien n'est noté. Notez les mots
   que Siri dit vraiment.
4. ✓ Ouvrez HydroBar sur la montre avant de faire l'accueil de l'iPhone → la même phrase, sans
   touche d'ajout. Sur l'iPhone, l'accueil est toujours là, même après avoir fermé et rouvert l'app.
5. ✓ Terminez l'accueil de l'iPhone sans rien changer → la montre passe à l'écran d'aujourd'hui en
   quelques secondes.
6. ★ ✓ Ouvrez HydroBar sur la montre → l'écran d'aujourd'hui, avec le même total et le même objectif
   que l'iPhone. Avant lui, vous pouvez voir « Ouvrez HydroBar sur votre iPhone pour commencer. » et
   « L'app doit y être installée et à jour. »
7. ✓ Si cette phrase reste, ouvrez HydroBar sur l'iPhone → elle disparaît en quelques secondes.
8. ✓ Regardez l'écran → de haut en bas : l'anneau d'eau et son pourcentage, le total (« 145 /
   200 cl »), une grande touche (« + 25 cl »). Un bouton à gauche en haut, un autre à droite. Rien
   n'est coupé.
9. ✓ Comparez la touche à l'iPhone → c'est votre première touche, avec la même quantité et la même
   icône.

## Ajouter et annuler

10. ★ ✓ Touchez « + 25 cl » → la montre vibre, l'eau monte, et « Annuler » remplace le total.
11. ✓ Attendez 5 secondes → le total revient, avec le verre en plus.
12. ★ ✓ Ajoutez un verre, puis touchez « Annuler » → une petite vibration, et l'ancien total
    revient.
13. ✓ Regardez l'iPhone → le verre annulé n'y est pas.
14. ✓ Touchez deux fois vite « + 25 cl » → deux verres. La seconde fois n'annule pas la première.
15. ✓ Touchez alors « Annuler » → seul le dernier verre part.
16. ◐ Ajoutez de quoi passer l'objectif → la vibration est différente et l'anneau change de couleur.

## La couronne

17. ★ ✓ Tournez la couronne sans toucher l'écran d'abord → la quantité de la touche change cran par
    cran, avec la même boisson.
18. ✓ Touchez la touche → c'est la quantité choisie qui est notée, et elle reste affichée.
19. ✓ Ouvrez Journal, fermez-le, puis tournez la couronne → la quantité change encore, sans toucher
    l'écran.
20. ◐ Baissez le poignet, relevez-le aussitôt, puis tournez → la quantité change encore.
21. ✓ Tournez, puis lâchez, et gardez le poignet levé. Sur l'iPhone, changez la boisson de votre
    première touche → la touche de la montre prend la nouvelle icône et garde la quantité choisie.
22. ⌚ Choisissez une autre quantité, puis laissez la montre plus d'une heure → la touche est revenue
    à votre première touche.

## Toucher deux fois

Le geste du pouce et de l'index, sur les montres qui l'ont. Il se règle dans les réglages de la
montre.

23. ★ ⌚ Sur l'écran d'aujourd'hui, touchez deux fois pouce et index → un verre est noté, comme avec
    la touche.
24. ⌚ Ouvrez Journal et refaites le geste → aucun verre n'est noté.
25. ⌚ Ouvrez Boissons et refaites le geste → aucun verre n'est noté.

## Boissons

26. ✓ Touchez le bouton en haut à gauche → « Boissons » : les touches de l'iPhone, dans le même
    ordre, avec icône, nom et volume.
27. ✓ Touchez une boisson → la montre vibre, la liste se ferme, puis l'eau monte et « Annuler »
    s'affiche.
28. ✓ Touchez deux fois vite la même boisson → un seul verre est noté.
29. ✓ Ouvrez Boissons, fermez par la croix et touchez aussitôt « + 25 cl » → un verre est noté.
    Notez si le premier toucher ne fait rien.

## Journal

30. ✓ Touchez le bouton en haut à droite → « Journal » : les prises du jour, la plus récente en
    haut, avec leur heure et leur volume.
31. ✓ Balayez une prise vers la gauche, jusqu'au bout → un bouton rouge apparaît, rien n'est encore
    supprimé.
32. ✓ Touchez ce bouton → la prise part de la montre, puis de l'iPhone.
33. ✓ Supprimez une prise sur l'iPhone, HydroBar ouvert sur la montre → elle disparaît aussi de la
    montre.
34. ✓ Descendez en bas de la liste → votre série (« 12 jours réguliers »), si l'iPhone l'affiche
    (Réglages › Série › « Afficher la série et les jalons »).
35. ✓ Supprimez toutes les prises du jour, sur un jour d'essai → « Rien de noté aujourd'hui. Touchez
    + pour commencer. »

## L'iPhone dans la poche

36. ★ ◐ iPhone verrouillé dans la poche, notez un verre au poignet, attendez une minute, puis
    regardez le widget de l'iPhone sans ouvrir HydroBar → le total a suivi. Ouvrez ensuite l'app →
    une seule prise.
37. ✓ Notez un verre au poignet peu avant un rappel prévu → le rappel n'arrive pas à l'heure prévue,
    il est repoussé.
38. ◐ Laissez venir un rappel, iPhone verrouillé → il sonne une seule fois, au poignet.
39. ★ ◐ Touchez le bouton d'ajout de ce rappel, au poignet → le verre est sur l'iPhone, puis dans
    HydroBar sur la montre.
40. ✓ Notez un verre sur l'iPhone, puis ouvrez HydroBar sur la montre → le total est le même.
41. ⌚ Notez un verre sur le Mac → il arrive sur la montre une fois que l'iPhone l'a reçu.
42. ✓ Sur l'iPhone, changez l'unité (Réglages › Hydratation › « Unité ») → toute la montre suit.
43. ✓ Sur l'iPhone, changez « Votre objectif quotidien », dans le même écran → le total et le
    pourcentage suivent.
44. ⌚ Avec le pack Soutien, changez la couleur de l'anneau (Réglages › Apparence) → l'anneau de la
    montre suit.

## L'iPhone loin, puis de retour

Sur la montre, activez le mode Avion et vérifiez que Bluetooth et le Wi-Fi sont bien coupés.

45. ★ ✓ Notez trois verres à une minute d'écart → la montre les compte tous les trois.
46. ✓ Ouvrez Journal → une petite horloge à côté de ces trois prises.
47. ✓ Notez un quatrième verre et touchez « Annuler » → il n'est plus dans Journal.
48. ✓ Éteignez la montre, rallumez-la, déverrouillez-la, toujours en mode Avion → les trois verres
    sont là.
49. ★ ✓ Coupez le mode Avion et rouvrez HydroBar sur la montre → les horloges disparaissent. Sur
    l'iPhone, trois prises, chacune à son heure, sans doublon.
50. ★ ◐ Refaites l'essai 45, puis quittez HydroBar sur la montre. Coupez le mode Avion sans rouvrir
    l'app, attendez quelques minutes, et regardez le widget de l'iPhone sans ouvrir HydroBar → les
    trois verres sont dans le total. Notez le temps qu'il a fallu. À refaire quelques heures après
    la dernière ouverture de l'app iPhone.
51. ⌚ Redémarrez l'iPhone sans le déverrouiller, puis notez un verre au poignet → la petite horloge
    reste dans Journal.
52. ⌚ Déverrouillez l'iPhone, puis rouvrez HydroBar sur la montre → l'horloge disparaît, une seule
    prise sur l'iPhone.

## Minuit

53. ★ ✓ Posez la complication (essai 57) et n'ouvrez pas HydroBar après minuit. Le matin, regardez
    le cadran → 0, et l'objectif du jour. Pas le total d'hier.
54. ✓ Gardez HydroBar ouvert sur la montre en passant minuit → le total repasse à 0 en une minute au
    plus, sans rouvrir l'app.
55. ✓ Notez un verre à 23 h 58, montre en mode Avion, et reconnectez le matin → la prise est à hier,
    23 h 58, sur l'iPhone.
56. ✓ Donnez à demain un autre objectif (Réglages › Hydratation › « Objectif par jour de la
    semaine ») et n'ouvrez rien après minuit → la complication montre ce nouvel objectif.

## Complications

Deux cadrans au moins : **Infographie** pour les coins et les cercles, **Infographie modulaire**
pour le grand rectangle. Un cadran avec une ligne de texte, comme **Utilitaire**, pour la ligne.

57. ✓ Ajoutez HydroBar à chaque emplacement → dans la liste, un exemple ; sur le cadran, vos
    chiffres.
58. ✓ Regardez un cercle → une jauge et le pourcentage (« 72% »).
59. ✓ Regardez un coin → le total en texte courbe (« 145 cl »), la jauge dessous. Rien n'est coupé.
60. ✓ Regardez le rectangle → « 145 / 200 cl », le pourcentage, la série si elle est affichée, une
    barre.
61. ✓ Regardez la ligne → une goutte et « 145 / 200 cl », ou le total seul si la place manque.
62. ★ ✓ Notez un verre dans l'app, puis revenez au cadran → la complication montre le nouveau total.
63. ⌚ Notez un verre sur l'iPhone sans toucher la montre → la complication suit, souvent en quelques
    minutes. Le système limite ces mises à jour chaque jour.
64. ✓ Touchez la complication, HydroBar fermé → l'app s'ouvre sur la touche d'ajout.
65. ✓ Laissez Boissons ouvert, revenez au cadran, touchez la complication → la liste est fermée, la
    touche d'ajout est visible.
66. ✓ Passez le cadran en une seule couleur → la jauge et les chiffres restent lisibles.
67. ✓ Passez l'unité en millilitres sur l'iPhone → dans le coin et sur la ligne, aucun nombre n'est
    coupé.
68. ⌚ Redémarrez la montre et regardez le cadran avant de la déverrouiller → une goutte, sans
    chiffre.
69. ⌚ Déverrouillez-la sans ouvrir HydroBar → vos chiffres reviennent. Notez au bout de combien de
    temps : 15 minutes environ sont prévues.
70. ✓ Ouvrez la pile intelligente (tournez la couronne vers le haut, sur le cadran) et ajoutez
    HydroBar → le rectangle, avec vos chiffres.

## Siri

Au poignet, il faut dire la phrase exacte. Siri note toujours votre première touche, même si la
couronne est sur une autre quantité.

71. ★ ◐ HydroBar fermé, dites « Dis Siri, ajoute de l'eau dans HydroBar » → « Ajouté : 25 cl, Eau.
    Aujourd'hui : 145 cl sur 200 cl (72 %). » L'app ne s'ouvre pas.
72. ★ ⌚ iPhone verrouillé, HydroBar fermé sur la montre, un rappel prévu dans 5 minutes : demandez
    un verre à Siri au poignet → le rappel n'arrive pas à l'heure prévue, il est repoussé. À refaire
    quelques heures après la dernière ouverture de l'app iPhone.
73. ⌚ « Dis Siri, note une boisson dans HydroBar » → même réponse, un verre de plus.
74. ⌚ « Dis Siri, ajouter de l'eau dans HydroBar » → même réponse.
75. ⌚ « Dis Siri, note un verre dans HydroBar » → même réponse.
76. ⌚ « Dis Siri, noter un verre dans HydroBar » → même réponse.
77. ◐ Regardez Journal et l'iPhone → une seule prise par demande.
78. ◐ Demandez à Siri le verre qui atteint l'objectif → la réponse finit par « Objectif atteint ! »
    L'iPhone peut envoyer ensuite sa propre notification : la phrase arrive alors deux fois, c'est
    normal.
79. ◐ HydroBar ouvert, demandez un verre à Siri, puis fermez Siri → « Annuler » s'affiche 5
    secondes.
80. ◐ Journal ouvert, demandez un verre, fermez Siri, puis Journal, le tout en moins de 30 secondes
    → « Annuler » s'affiche 5 secondes.
81. ⌚ En mode Avion, si Siri répond : demandez un verre, puis reconnectez → une seule prise, à
    l'heure de la demande.
82. ⌚ Dans Raccourcis, faites un raccourci qui lance deux fois « Ajouter une boisson », et lancez-le
    au poignet à un verre de l'objectif → deux verres, et une seule des deux réponses dit « Objectif
    atteint ! » Si l'action n'est pas proposée, notez-le.

## Bouton Action (Ultra seulement)

83. ⌚ Sur la montre, Réglages › Bouton Action, choisissez « Raccourci » → « Ajouter une boisson »,
    de HydroBar, est proposé.
84. ⌚ Appuyez une fois sur le bouton → un verre est noté, votre première touche.
85. ⌚ Appuyez deux fois à quelques secondes d'écart → deux verres.
86. ⌚ Appuyez avec HydroBar ouvert → « Annuler » s'affiche. Notez s'il est encore là quand la
    réponse disparaît.

## Écran toujours allumé

Sur les montres qui l'ont (pas la SE 2).

87. ⌚ HydroBar ouvert, baissez le poignet → il reste l'anneau et le total. La touche et les deux
    boutons du haut disparaissent, sans rond vide à leur place.
88. ⌚ Poignet baissé, touchez l'endroit de la touche → la montre se réveille, aucun verre n'est
    noté.
89. ⌚ Ouvrez Journal et baissez le poignet → les noms, les heures et les volumes sont masqués. Même
    chose avec Boissons.
90. ⌚ Dans les réglages de la montre, masquez les données des complications quand l'écran est au
    repos, puis baissez le poignet → la jauge reste, les chiffres disparaissent.
91. ⌚ Relevez le poignet → tout revient, rien n'a été noté.

## VoiceOver, mouvement et grandes tailles

92. ✓ VoiceOver activé, touchez l'anneau → « Hydratation : 72 pour cent, 145 cl sur 200 cl ».
93. ✓ Touchez la touche → « Ajouter une boisson », puis « 25 cl · Eau ».
94. ⌚ Sur la touche, balayez vers le haut ou le bas → la quantité change et est lue.
95. ✓ Ajoutez un verre → « Ajouté : 25 cl · Eau », et « Annuler » reste 10 secondes.
96. ◐ Touchez « Annuler » → « Boisson retirée : 25 cl · Eau. », puis le nouveau total.
97. ✓ Notez une boisson depuis Boissons → l'annonce est dite en entier, une fois la liste fermée.
98. ✓ En mode Avion, notez un verre et touchez-le dans Journal → la lecture finit par « pas encore
    envoyée à l'iPhone ».
99. ✓ Dans Journal, sur une prise, cherchez l'action « Supprimer l'entrée » → elle existe, et retire
    la prise.
100. ✓ Touchez la complication rectangle → « 72 %, 145 centilitres sur 200 centilitres », puis la
     série.
101. ✓ Activez « Réduire les animations » et ajoutez un verre → l'eau change de niveau d'un coup.
102. ✓ Réglez le texte à la plus grande taille → sur les trois écrans, rien n'est coupé, et la
     touche reste entière.
103. ✓ Texte à la plus grande taille, regardez le rectangle sur le cadran → le total et le
     pourcentage se lisent.

## Vu en partie

- **3, 71, 77, 78, 79, 80** : lancés depuis l'app Raccourcis de la montre, pas à la voix. Les phrases
  affichées sont justes, et chaque demande note une seule prise.
- **16** : la couleur change. La vibration reste à sentir.
- **20** : app quittée puis rouverte. Pas de poignet baissé.
- **36** : app de l'iPhone arrêtée. Elle s'est réveillée et a noté le verre en 4 secondes, HydroBar
  ouvert sur la montre. L'iPhone n'était pas verrouillé.
- **38, 39** : avec une notification imitée, iPhone verrouillé. Elle s'affiche au poignet, et son
  bouton note le verre sur l'iPhone, puis sur la montre. Reste à voir si un vrai rappel sonne une
  seule fois.
- **50** : les trois verres sont arrivés sans rouvrir l'app de la montre, mais grâce à un envoi resté
  en route. L'envoi différé, lui, n'existe pas au simulateur.
- **96** : la phrase commence bien, puis VoiceOver lit l'anneau presque aussitôt. À écouter.

## Suppositions vérifiées au simulateur

- **Bouton d'un rappel touché au poignet** : la réponse va bien à l'app de l'iPhone (39).
- **Fin de rotation de la couronne** : la touche prend la nouvelle boisson et garde la quantité (21).
- **Retour de la couronne** après une liste : elle répond sans toucher l'écran (19).
- **Réponse par-dessus l'app** : « Annuler » est encore là quand la réponse de Raccourcis se ferme
  (79, 80).
- **Pile intelligente** : HydroBar s'y propose seul sous l'objectif, et s'en retire une fois
  l'objectif atteint (70).
- **Minuit** : le cadran repart de 0, app fermée, au vrai minuit (53, 55, 56). App ouverte, 7
  secondes après un minuit déplacé par le fuseau horaire (54).

Démenties, puis corrigées :

- **Texte courbe du coin** : pas de limite de 8 caractères. Le cadran coupait « 354,5 cl ». HydroBar
  propose maintenant plusieurs textes, et la montre prend le plus long qui tient (59, 67).
- **Rectangle** : le pourcentage et la série étaient trop petits, 9 points (60).
- **Refus dans Raccourcis** : la phrase sortait en anglais. Elle suit maintenant la langue de la
  montre (3).
- **VoiceOver** : le nom de la boisson choisie dans Boissons était coupé (97).

## Ce qui n'a jamais tourné

Le simulateur ne sait pas le faire. À voir sur une vraie montre :

- **Réveil de l'iPhone quand l'app de la montre n'est pas à l'écran** (Siri, bouton Action, retour à
  portée). Le verre part alors par un envoi différé (`transferUserInfo`), qu'Apple dit absent du
  simulateur. On suppose que cet envoi réveille l'app de l'iPhone. Sinon le verre n'est pas perdu,
  mais il arrive tard et le rappel sonne quand même. Essais 50, 51 et 72. S'ils échouent, la suite
  prévue : l'app de la montre demandera un réveil en arrière-plan (`scheduleBackgroundRefresh`) tant
  que sa file n'est pas vide.
- **Mise à jour de la complication par l'iPhone** : même raison. Essai 63.
- **Réveil de l'iPhone, app de la montre ouverte.** Refaites l'essai 36 iPhone verrouillé, puis après
  avoir fermé HydroBar en la balayant vers le haut dans les apps ouvertes.
- **Toucher deux fois** : au simulateur, même une app d'essai réduite à un bouton ne réagit pas.
  Essais 23 à 25.
- **Poignet levé ou baissé** (`scenePhase`) et **écran toujours allumé**, fond rond des boutons du
  haut compris. Essais 20, 87 à 91.
- **Emplacement du fichier de la complication** après un redémarrage. S'il est faux, les chiffres
  reviennent en 1 heure au lieu de 15 minutes. Essais 68 et 69.
- **Siri à la voix.** On ne sait pas si Siri lit nos phrases telles quelles, refus compris :
  « Ouvrez HydroBar sur votre iPhone pour commencer. », « Rien n'a été noté. Déverrouillez votre
  montre, puis recommencez. » et « Rien n'a été noté : la montre n'a pas pu l'enregistrer.
  Recommencez. » Les deux dernières sont difficiles à provoquer : si vous en entendez une, notez-la.
- **Bouton Action** : le simulateur ne propose pas « Raccourci » et oublie le choix fait. Dans
  « Commande », la montre propose aussi « De votre iPhone › HydroBar » : c'est le bouton du Centre de
  contrôle de l'iPhone, avec la première touche. Essayez-le : un appui doit noter un seul verre.
  Essais 83 à 86.
- **Vibrations**, partout.
- **Traductions** : les textes de la montre dans les huit autres langues n'ont pas été relus par des
  personnes dont c'est la langue. En allemand et en japonais, au plus grand texte, rien n'est coupé.

## Avant la fusion

Partie technique, pour la fusion de `aedhx/watch` avec `aedhx/ios-integration`, après la sortie de
la V1. Une fusion à blanc, le 23 décembre 2026 (contre `14e1048`), donne six fichiers en conflit :

- `HydrationManager+Widget.swift` : garder `shownSnapshot(now:)` de la montre, une seule ligne
  `goalsAhead`, dans cette fonction, et le filtre `hasNoted` de l'autre branche dans
  `writeWidgetSnapshot`.
- `HydrationStore.swift` : même idée des deux côtés sous deux noms. Garder `hasUnsavedChanges`, puis
  remplacer `isSaved` par `!hasUnsavedChanges` dans `WatchHost.swift` ; garder `hasNoted`.
- `AppGroupStore.swift` : garder `drink.id ?? UUID()` dans `enqueue`, sinon un verre de la montre ne
  peut plus être annulé au poignet ; garder `remove(id:)` qui rend un `Bool` et la relecture stricte
  de la clé. Plafond de 600 lignes.
- `HydroBariOSApp.swift` : garder `OnboardingGate.noteFinished(in: .standard)`, et l'appel à
  `manager.syncToAppGroup()` juste après. Sans lui, la montre attend son premier état. Adapter le
  test `finishingTheOnboardingSendsTheState`, qui cherche l'ancienne ligne.
- `GoalsAheadTests.swift` : garder la version de la montre.
- `PendingDrinkTests.swift` : les mêmes vérifications, écrites de deux façons. En garder une.

`consumePendingDrinks` n'existe plus sur `aedhx/ios-integration`. Git ne le signalera pas, la
construction oui : adapter `HydrationManager+Widget.swift`, `WatchHostTests.swift` et
`PendingDrinkIdentityTests.swift` à `waitingDrinks` et `applyPending(_:from:goalOn:)`.

Deux défauts que ni Git ni la construction ne signaleront. Sur `aedhx/ios-integration`, une prise
reste dans la file jusqu'à son écriture au journal ; elle peut donc être aux deux endroits. Écrire
un test pour chacun pendant la fusion :

- `WatchHost.watchState` doit ignorer les prises en attente que le journal connaît déjà
  (`hasNoted`). Sinon elles comptent deux fois, dès que le disque de l'iPhone est plein ;
- `WatchHost.applyWatchOutbox` retire une prise de la file **ou** du journal ; il faudra la retirer
  des deux. Sinon un verre annulé peut rester au journal, si le disque se libère au mauvais moment.

Après la fusion : tous les tests, puis les essais ★.

## Avant l'envoi à l'App Store

La fiche demandera sans doute des captures d'écran de la montre. À vérifier le moment venu.
