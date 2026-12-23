# Essayer les fiches et le coach

Une liste à suivre sur l'iPhone et le Mac, sans rien connaître au code. ★ : l'essentiel, à faire
en premier. Après la flèche, ce que tu dois voir. Si c'est autre chose, dis à Claude le numéro et
ce que tu vois.

L'app Mac de cette version n'a **jamais été lancée** : ses écrans ont été vus en images, avec des
données inventées.

## Avant de commencer

1. ★ **Sauvegarde d'abord**, sur l'iPhone et sur le Mac : Réglages › Données › « Sauvegarder
   (JSON)… ». Garde les deux fichiers. Les essais se font avec tes vraies données.
2. ★ **L'installation**, c'est Claude qui s'en charge : dis-lui « installe la version du coach sur
   mon iPhone », puis « et sur mon Mac ».

## Voir un conseil sans attendre

Le coach parle peu : il lui faut 10 jours notés sur les 28 derniers, il ne dit rien dans les deux
dernières heures de ta journée, et ne pas en voir un jour donné est normal. Pour en voir un tout de
suite, dis à Claude, en précisant « sur l'iPhone » ou « sur le Mac » :

| Dis à Claude | Tu verras |
|---|---|
| « montre-moi le creux » | « Petite pause », avec « Boire … » |
| « montre-moi le café » | le conseil du café, avec « Compris » |
| « montre-moi le jour faible » | « Bien commencer la journée » |
| « montre-moi un conseil arrêté » | dans Réglages, un conseil refusé trois fois, avec « Rallumer » |

« Boire … » note un vrai verre : annule-le après l'essai. Si ton objectif du jour est déjà atteint,
ce bouton n'ajoute rien, et c'est normal.

## iPhone

3. ★ « Montre-moi le creux », puis touche « Boire … » → un seul verre s'ajoute, de la quantité
   écrite sur le bouton.
4. ★ La plaque suivante demande « En faire une habitude ? ». Touche « Choisir un moment », choisis,
   enregistre → la carte « Vos habitudes » apparaît dans les statistiques. Si tu as déjà un moment,
   la question ne vient pas : retire-le d'abord.
5. Redemande le creux, puis touche ✕ → rien ne s'ajoute, et le coach se tait jusqu'au lendemain.
6. ★ Dans Réglages, choisis le suivi médical → plus aucun conseil, et la ligne « Coach » dit
   pourquoi. Remets ensuite ta réponse.
7. Note un café et ouvre le journal du jour → une ligne donne la caféine. Touche-la → sa fiche
   s'ouvre.
8. « Montre-moi un conseil arrêté », puis Réglages › Coach → « Rallumer » le fait disparaître de la
   liste. Sans cette aide, il faudrait refuser le même conseil trois fois, à 7 jours d'écart : au
   moins 14 jours.
9. Ouvre trois fiches « Comprendre », et la source de l'une d'elles.

## Mac

10. ★ Ouvre et ferme HydroBar depuis la barre des menus → comme avant, sans vide sous « Maintenir
    pour ajouter ».
11. ★ « Montre-moi le creux » → la plaque est sous ce bouton. Double-clique sur « Boire … » → un seul
    verre s'ajoute.
12. ★ Clique « Choisir un moment » → l'éditeur remplace le contenu, sans autre fenêtre. Choisis
    « Autre moment » et tape quelques mots, clique ailleurs pour fermer, rouvre → tes mots sont là,
    pendant une demi-heure. Au-delà, HydroBar s'ouvre sur l'anneau.
13. Dans l'éditeur, appuie sur Échap → il se ferme. Dis-nous si toute la fenêtre d'HydroBar se ferme
    avec lui. Entrée, elle, enregistre.
14. Refais l'essai 12 depuis Statistiques › « Vos habitudes » → la même chose. Après
    « Enregistrer », tu reviens à « Vos habitudes ».
15. Déplie le journal, avec une plaque au-dessus, et retire des prises → le journal ne bouge pas,
    même si la plaque s'en va. Sa place reste vide jusqu'à ce que tu replies le journal.
16. Avec un défi en cours, une plaque et le journal déplié → tu peux toujours atteindre
    « Réinitialiser ma journée », au besoin en faisant défiler.
17. Note un café, déplie le journal et clique la ligne de caféine → la fiche s'ouvre, et HydroBar
    reste ouvert.
18. « Montre-moi un conseil arrêté », puis Réglages › Hydratation › Coach → « Rallumer ». Éteins puis
    rallume le coach.
19. Si tu utilises VoiceOver ou « Réduire les animations » : la plaque se lit titre puis phrase, le
    ✕ dit « Non merci », et rien ne glisse.

## Les deux ensemble

20. ★ Éteins le coach sur l'iPhone → il s'éteint sur le Mac.
21. Refuse un conseil sur l'un → il ne revient pas sur l'autre le même jour.
22. Écris un moment à toi (« Autre moment ») → l'autre appareil n'en reçoit que l'heure, jamais tes
    mots.

## Pour Claude : les commandes

Ne rien installer ni lancer sans l'accord d'Antoine : ces apps lisent ses vraies données. Vérifier
d'abord que les deux sauvegardes JSON existent.

- **iPhone** : schéma HydroBariOS, configuration Debug signée, installée avec Xcode ou
  `xcrun devicectl device install app`. Puis, une valeur par phrase :

  `xcrun devicectl device process launch --terminate-existing --device <id> com.adxcool.HydroBar -- -HBCoach dip`

- **Mac** : schéma HydroBar, configuration Debug **signée**, dans un autre dossier que `build/dd`,
  dont l'app n'est pas signée et ne doit pas être lancée. Quitter HydroBar, puis :

  `open -n <dossier>/Build/Products/Debug/HydroBar.app --args -HBCoach dip`

- Les valeurs : `dip` (creux), `coffee` (café), `weak` (jour faible), `stopped` (conseil arrêté).
  Elles n'existent qu'en Debug.
- Chaque lancement avec `-HBCoach` efface ce que le coach a retenu (acceptations et refus), et
  `stopped` y écrit trois refus. C'est un réglage synchronisé : l'autre appareil suit. Finir par
  « Rallumer », puis relancer l'app sans argument.

## Fusion avec `aedhx/watch`

Fusion à blanc faite le 23 décembre 2026 : sept fichiers en conflit. Les mêmes sept le sont
déjà entre `aedhx/ios-integration` et `aedhx/watch` : le coach n'en ajoute aucun.

- `HydroBarBrand/BrandFonts.swift`
- `HydroBarCore/AppGroupStore.swift`
- `HydroBarCore/HydrationStore.swift`
- `HydroBarShared/HydrationManager+Widget.swift`
- `HydroBariOS/HydroBariOSApp.swift` : le seul que le coach modifie aussi
- `HydroBarTests/GoalsAheadTests.swift`
- `HydroBarTests/PendingDrinkTests.swift`

Après la fusion :

- vérifier que l'app de la montre compile avec les nouveaux fichiers de `HydroBarCore`
  (`Coach`, `CoachLog`, `CoachPlateState`, `PopoverPlateState`, `PopoverHeight`, `HabitCue`,
  `HabitCueDraft`, `HabitCueEditing`, `Caffeine`) ;
- rejouer `src/scripts/check-core-standalone.sh`, que la branche de la montre modifie ;
- ajouter ce document au tableau de `docs/README.md`, à côté de `TESTFLIGHT_WATCH.md`. Il n'y
  est pas encore, pour ne pas créer un conflit de plus.
