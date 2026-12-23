# Essayer HydroBar sur une Apple Watch

Il faut une Apple Watch sous watchOS 11 ou plus (Series 6, SE 2, Ultra ou plus récente), jumelée à
votre iPhone. Les textes cités sont ceux de l'app en français, avec des centilitres.

**Rien de ce guide n'a encore été essayé**, ni sur une montre, ni sur un simulateur. Voir « Ce qui
n'a jamais tourné », à la fin.

Chaque ligne donne un geste, puis le résultat attendu après la flèche. Si le résultat est autre,
notez le numéro, le modèle de la montre et ce que vous voyez.

## Les 10 essais à faire en premier

Ils portent une étoile ★ dans la suite. Faites d'abord l'installation (essais 1 et 2) et posez une
complication (essai 53). L'essai 49 demande une nuit.

- **Essai 3** : le premier lancement montre vos chiffres.
- **Essai 7** : la touche note un verre.
- **Essai 9** : « Annuler » le retire.
- **Essai 14** : la couronne change la quantité.
- **Essai 20** : toucher deux fois note un verre.
- **Essai 33** : l'iPhone verrouillé reçoit le verre.
- **Essais 42 à 46** : trois verres loin de l'iPhone, puis le retour.
- **Essai 49** : le cadran repart de zéro le matin.
- **Essai 58** : la complication suit un ajout.
- **Essai 67** : Siri note un verre.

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

1. Branchez l'iPhone au Mac. Dans Xcode, schéma **HydroBariOS**, choisissez votre iPhone, puis
   lancez → HydroBar s'ouvre sur l'iPhone, avec vos prises et vos réglages.
2. Sur l'iPhone, ouvrez l'app Watch, puis touchez « Installer » à côté de HydroBar si l'app n'y est
   pas déjà → l'icône HydroBar apparaît sur la montre.

## Premier lancement

3. ★ Ouvrez HydroBar sur la montre → l'écran d'aujourd'hui, avec le même total et le même objectif
   que l'iPhone. Avant lui, vous pouvez voir « Ouvrez HydroBar sur votre iPhone pour commencer. » et
   « L'app doit y être installée et à jour. »
4. Si cette phrase reste, ouvrez HydroBar sur l'iPhone → elle disparaît en quelques secondes.
5. Regardez l'écran → de haut en bas : l'anneau d'eau et son pourcentage, le total (« 145 /
   200 cl »), une grande touche (« + 25 cl »). Un bouton à gauche en haut, un autre à droite. Rien
   n'est coupé.
6. Comparez la touche à l'iPhone → c'est votre première touche, avec la même quantité et la même
   icône.

## Ajouter et annuler

7. ★ Touchez « + 25 cl » → la montre vibre, l'eau monte, et « Annuler » remplace le total.
8. Attendez 5 secondes → le total revient, avec le verre en plus.
9. ★ Ajoutez un verre, puis touchez « Annuler » → une petite vibration, et l'ancien total revient.
10. Regardez l'iPhone → le verre annulé n'y est pas.
11. Touchez deux fois vite « + 25 cl » → deux verres. La seconde fois n'annule pas la première.
12. Touchez alors « Annuler » → seul le dernier verre part.
13. Ajoutez de quoi passer l'objectif → la vibration est différente et l'anneau change de couleur.

## La couronne

14. ★ Tournez la couronne sans toucher l'écran d'abord → la quantité de la touche change cran par
    cran, avec la même boisson.
15. Touchez la touche → c'est la quantité choisie qui est notée, et elle reste affichée.
16. Ouvrez Journal, fermez-le, puis tournez la couronne → la quantité change encore, sans toucher
    l'écran.
17. Baissez le poignet, relevez-le aussitôt, puis tournez → la quantité change encore.
18. Tournez, puis lâchez, et gardez le poignet levé. Sur l'iPhone, changez la boisson de votre
    première touche → la touche de la montre prend la nouvelle icône et garde la quantité choisie.
19. Choisissez une autre quantité, puis laissez la montre plus d'une heure → la touche est revenue à
    votre première touche.

## Toucher deux fois

Le geste du pouce et de l'index, sur les montres qui l'ont. Il se règle dans les réglages de la
montre.

20. ★ Sur l'écran d'aujourd'hui, touchez deux fois pouce et index → un verre est noté, comme avec la
    touche.
21. Ouvrez Journal et refaites le geste → aucun verre n'est noté.
22. Ouvrez Boissons et refaites le geste → aucun verre n'est noté.

## Boissons

23. Touchez le bouton en haut à gauche → « Boissons » : les touches de l'iPhone, dans le même ordre,
    avec icône, nom et volume.
24. Touchez une boisson → la montre vibre, la liste se ferme, puis l'eau monte et « Annuler »
    s'affiche.
25. Touchez deux fois vite la même boisson → un seul verre est noté.
26. Ouvrez Boissons, fermez par la croix et touchez aussitôt « + 25 cl » → un verre est noté. Notez
    si le premier toucher ne fait rien.

## Journal

27. Touchez le bouton en haut à droite → « Journal » : les prises du jour, la plus récente en haut,
    avec leur heure et leur volume.
28. Balayez une prise vers la gauche, jusqu'au bout → un bouton rouge apparaît, rien n'est encore
    supprimé.
29. Touchez ce bouton → la prise part de la montre, puis de l'iPhone.
30. Supprimez une prise sur l'iPhone, HydroBar ouvert sur la montre → elle disparaît aussi de la
    montre.
31. Descendez en bas de la liste → votre série (« 12 jours réguliers »), si l'iPhone l'affiche
    (Réglages › Série › « Afficher la série et les jalons »).
32. Supprimez toutes les prises du jour, sur un jour d'essai → « Rien de noté aujourd'hui. Touchez +
    pour commencer. »

## L'iPhone dans la poche

33. ★ iPhone verrouillé dans la poche, notez un verre au poignet, attendez une minute, puis regardez
    l'iPhone → le total a suivi, une seule prise.
34. Notez un verre au poignet peu avant un rappel prévu → le rappel n'arrive pas à l'heure prévue,
    il est repoussé.
35. Laissez venir un rappel, iPhone verrouillé → il sonne une seule fois, au poignet.
36. Touchez le bouton d'ajout de ce rappel, au poignet → le verre est sur l'iPhone, puis dans
    HydroBar sur la montre.
37. Notez un verre sur l'iPhone, puis ouvrez HydroBar sur la montre → le total est le même.
38. Notez un verre sur le Mac → il arrive sur la montre une fois que l'iPhone l'a reçu.
39. Sur l'iPhone, changez l'unité (Réglages › Hydratation › « Unité ») → toute la montre suit.
40. Sur l'iPhone, changez « Votre objectif quotidien », dans le même écran → le total et le
    pourcentage suivent.
41. Avec le pack Soutien, changez la couleur de l'anneau (Réglages › Apparence) → l'anneau de la
    montre suit.

## L'iPhone loin, puis de retour

Sur la montre, activez le mode Avion et vérifiez que Bluetooth et le Wi-Fi sont bien coupés.

42. ★ Notez trois verres à une minute d'écart → la montre les compte tous les trois.
43. Ouvrez Journal → une petite horloge à côté de ces trois prises.
44. Notez un quatrième verre et touchez « Annuler » → il n'est plus dans Journal.
45. Éteignez la montre, rallumez-la, déverrouillez-la, toujours en mode Avion → les trois verres
    sont là.
46. ★ Coupez le mode Avion et rouvrez HydroBar sur la montre → les horloges disparaissent. Sur
    l'iPhone, trois prises, chacune à son heure, sans doublon.
47. Redémarrez l'iPhone sans le déverrouiller, puis notez un verre au poignet → la petite horloge
    reste dans Journal.
48. Déverrouillez l'iPhone, puis rouvrez HydroBar sur la montre → l'horloge disparaît, une seule
    prise sur l'iPhone.

## Minuit

49. ★ Posez la complication (essai 53) et n'ouvrez pas HydroBar après minuit. Le matin, regardez le
    cadran → 0, et l'objectif du jour. Pas le total d'hier.
50. Gardez HydroBar ouvert sur la montre en passant minuit → le total repasse à 0 en une minute au
    plus, sans rouvrir l'app.
51. Notez un verre à 23 h 58, montre en mode Avion, et reconnectez le matin → la prise est à hier,
    23 h 58, sur l'iPhone.
52. Donnez à demain un autre objectif (Réglages › Hydratation › « Objectif par jour de la semaine »)
    et n'ouvrez rien après minuit → la complication montre ce nouvel objectif.

## Complications

Deux cadrans au moins : **Infographie** pour les coins et les cercles, **Infographie modulaire**
pour le grand rectangle. Un cadran avec une ligne de texte, comme **Utilitaire**, pour la ligne.

53. Ajoutez HydroBar à chaque emplacement → dans la liste, un exemple ; sur le cadran, vos chiffres.
54. Regardez un cercle → une jauge et le pourcentage (« 72% »).
55. Regardez un coin → le total en texte courbe (« 145 cl »), la jauge dessous. Rien n'est coupé.
56. Regardez le rectangle → « 145 / 200 cl », le pourcentage, la série si elle est affichée, une
    barre.
57. Regardez la ligne → une goutte et « 145 / 200 cl », ou le total seul si la place manque.
58. ★ Notez un verre dans l'app, puis revenez au cadran → la complication montre le nouveau total.
59. Notez un verre sur l'iPhone sans toucher la montre → la complication suit, souvent en quelques
    minutes. Le système limite ces mises à jour chaque jour.
60. Touchez la complication, HydroBar fermé → l'app s'ouvre sur la touche d'ajout.
61. Laissez Boissons ouvert, revenez au cadran, touchez la complication → la liste est fermée, la
    touche d'ajout est visible.
62. Passez le cadran en une seule couleur → la jauge et les chiffres restent lisibles.
63. Passez l'unité en millilitres sur l'iPhone → dans le coin et sur la ligne, aucun nombre n'est
    coupé.
64. Redémarrez la montre et regardez le cadran avant de la déverrouiller → une goutte, sans chiffre.
65. Déverrouillez-la sans ouvrir HydroBar → vos chiffres reviennent. Notez au bout de combien de
    temps : 15 minutes environ sont prévues.
66. Ouvrez la pile intelligente (tournez la couronne vers le haut, sur le cadran) et ajoutez
    HydroBar → le rectangle, avec vos chiffres.

## Siri

Au poignet, il faut dire la phrase exacte. Siri note toujours votre première touche, même si la
couronne est sur une autre quantité.

67. ★ HydroBar fermé, dites « Dis Siri, ajoute de l'eau dans HydroBar » → « Ajouté : 25 cl, Eau.
    Aujourd'hui : 145 cl sur 200 cl (72 %). » L'app ne s'ouvre pas.
68. « Dis Siri, note une boisson dans HydroBar » → même réponse, un verre de plus.
69. « Dis Siri, ajouter de l'eau dans HydroBar » → même réponse.
70. « Dis Siri, note un verre dans HydroBar » → même réponse.
71. « Dis Siri, noter un verre dans HydroBar » → même réponse.
72. Regardez Journal et l'iPhone → une seule prise par demande.
73. Demandez à Siri le verre qui atteint l'objectif → la réponse finit par « Objectif atteint ! »
74. HydroBar ouvert, demandez un verre à Siri, puis fermez Siri → « Annuler » s'affiche 5 secondes.
75. Journal ouvert, demandez un verre, fermez Siri, puis Journal, le tout en moins de 30 secondes →
    « Annuler » s'affiche 5 secondes.
76. En mode Avion, si Siri répond : demandez un verre, puis reconnectez → une seule prise, à l'heure
    de la demande.

## Bouton Action (Ultra seulement)

77. Sur la montre, Réglages › Bouton Action, choisissez « Raccourci » → « Ajouter une boisson », de
    HydroBar, est proposé.
78. Appuyez une fois sur le bouton → un verre est noté, votre première touche.
79. Appuyez deux fois à quelques secondes d'écart → deux verres.
80. Appuyez avec HydroBar ouvert → « Annuler » s'affiche. Notez s'il est encore là quand la réponse
    disparaît.

## Écran toujours allumé

Sur les montres qui l'ont (pas la SE 2).

81. HydroBar ouvert, baissez le poignet → il reste l'anneau et le total. La touche et les deux
    boutons du haut disparaissent, sans rond vide à leur place.
82. Poignet baissé, touchez l'endroit de la touche → la montre se réveille, aucun verre n'est noté.
83. Ouvrez Journal et baissez le poignet → les noms, les heures et les volumes sont masqués. Même
    chose avec Boissons.
84. Dans les réglages de la montre, masquez les données des complications quand l'écran est au
    repos, puis baissez le poignet → la jauge reste, les chiffres disparaissent.
85. Relevez le poignet → tout revient, rien n'a été noté.

## VoiceOver, mouvement et grandes tailles

86. VoiceOver activé, touchez l'anneau → « Hydratation : 72 pour cent, 145 cl sur 200 cl ».
87. Touchez la touche → « Ajouter une boisson », puis « 25 cl · Eau ».
88. Sur la touche, balayez vers le haut ou le bas → la quantité change et est lue.
89. Ajoutez un verre → « Ajouté : 25 cl · Eau », et « Annuler » reste 10 secondes.
90. Touchez « Annuler » → « Boisson retirée : 25 cl · Eau. », puis le nouveau total.
91. Notez une boisson depuis Boissons → l'annonce est dite en entier, une fois la liste fermée.
92. En mode Avion, notez un verre et touchez-le dans Journal → la lecture finit par « pas encore
    envoyée à l'iPhone ».
93. Dans Journal, sur une prise, cherchez l'action « Supprimer l'entrée » → elle existe, et retire
    la prise.
94. Touchez la complication rectangle → « 72 %, 145 centilitres sur 200 centilitres », puis la
    série.
95. Activez « Réduire les animations » et ajoutez un verre → l'eau change de niveau d'un coup.
96. Réglez le texte à la plus grande taille → sur les trois écrans, rien n'est coupé, et la touche
    reste entière.
97. Texte à la plus grande taille, regardez le rectangle sur le cadran → le total et le pourcentage
    se lisent.

## Ce qui n'a jamais tourné

Aucune ligne de ce guide n'a été vue sur une montre ni sur un simulateur. Ce qui est vérifié : l'app
et sa complication se construisent, les règles de calcul passent leurs tests sur le Mac, et les
dessins ont été regardés sur des images faites sur le Mac.

Ce qui repose sur la documentation d'Apple ou sur une supposition :

- **Entrée et sortie de l'écran** (`scenePhase`). On suppose qu'il change à chaque poignet levé ou
  baissé. Sinon l'état n'est pas redemandé à l'iPhone. Essais 17, 37, 82.
- **Fin de rotation de la couronne** (`onIdle`). S'il ne vient pas, la touche garde l'ancienne
  boisson jusqu'à la sortie de l'écran. Essai 18.
- **Retour de la couronne** après une liste ou un poignet baissé (le focus). Sinon il faut toucher
  l'écran d'abord. Essais 14, 16, 17.
- **Texte courbe du coin.** La limite de 8 caractères vient d'un dessin imité. Essais 55 et 63.
- **Emplacement du fichier de la complication** après un redémarrage. S'il est faux, les chiffres
  reviennent en 1 heure au lieu de 15 minutes. Essai 65.
- **Pile intelligente.** HydroBar demande à y remonter tant que l'objectif n'est pas atteint. Le
  système décide, et aucun essai ne le prouve.
- **Refus lus par Siri.** Trois phrases existent quand rien ne peut être noté : « Ouvrez HydroBar
  sur votre iPhone pour commencer. », « Rien n'a été noté. Déverrouillez votre montre, puis
  recommencez. » et « Rien n'a été noté : la montre n'a pas pu l'enregistrer. Recommencez. » On ne
  sait pas si Siri les lit telles quelles. Difficiles à provoquer : si vous en entendez une,
  notez-la.
- **Réveil de l'iPhone par la montre**, app fermée. Essai 33. Refaites-le après avoir fermé HydroBar
  en la balayant vers le haut dans les apps ouvertes : la documentation ne dit pas ce qui se passe.
- **Réponse de Siri ou du bouton Action par-dessus l'app.** Si elle couvre l'écran sans que l'app le
  sache, « Annuler » peut finir avant d'être vu. Essais 74 et 80.
- **Boutons du haut au repos.** Leur fond rond pourrait rester. Essai 81.
- **Traductions** : les textes de la montre dans les huit autres langues n'ont pas été relus par des
  personnes dont c'est la langue.

## Avant la fusion

Partie technique, pour la fusion de `aedhx/watch` avec `aedhx/ios-integration`, après la sortie de
la V1. Une fusion à blanc, le 23 décembre 2026 (contre `ab7d5ce`), donne quatre fichiers en
conflit :

- `HydrationManager+Widget.swift` : garder `shownSnapshot(now:)` de la montre, une seule ligne
  `goalsAhead`, dans cette fonction, et le filtre `hasNoted` de l'autre branche dans
  `writeWidgetSnapshot`.
- `HydrationStore.swift` : même idée des deux côtés sous deux noms. Garder `hasUnsavedChanges`, puis
  remplacer `isSaved` par `!hasUnsavedChanges` dans `WatchHost.swift` et ses tests ; garder
  `hasNoted`.
- `AppGroupStore.swift` : garder `remove(id:)` qui rend un `Bool` et la relecture stricte de la clé.
  Plafond de 600 lignes.
- `PendingDrinkTests.swift` : les mêmes vérifications, écrites de deux façons. En garder une.

Deux points que Git ne signalera pas. Sur `aedhx/ios-integration`, une prise reste dans la file
jusqu'à son écriture au journal ; elle peut donc être aux deux endroits :

- `WatchHost.watchState` doit ignorer les prises en attente que le journal connaît déjà
  (`hasNoted`), sinon elles comptent deux fois ;
- `WatchHost.applyWatchOutbox` retire une prise de la file **ou** du journal ; il faudra la retirer
  des deux.

Si le correctif des objectifs datés (`c7de81d`) est porté d'abord sur `aedhx/ios-integration`,
`GoalsAheadTests.swift` sera aussi en conflit : garder la version de la montre.

Après la fusion : tous les tests, puis les 10 essais du début.
