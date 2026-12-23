# Essayer les fiches et le coach

Liste d'essais pour l'iPhone et le Mac. ★ : l'essentiel, à faire en premier.

**À savoir.** Le coach ne parle qu'avec au moins 10 jours notés sur les 28 derniers, dans
tes heures actives, jamais dans les deux dernières, et un conseil par jour et par sorte au
plus. Ne pas en voir un jour donné est normal. L'app Mac de cette branche n'a **jamais été
lancée** : ses écrans ont été vus en images, avec des données inventées.

Pour voir un conseil sans attendre, sur l'iPhone en débogage seulement : schéma
**HydroBariOS**, argument de lancement `-HBCoach dip` (creux), `coffee` ou `weak`.
Chaque lancement avec cet argument oublie les conseils déjà refusés ou acceptés : ne pas
l'utiliser pour l'essai des trois refus.

## iPhone

1. ★ **Le conseil.** Une seule plaque à la fois. « Boire … » ajoute un seul verre, de la
   quantité écrite sur le bouton. ✕ n'ajoute rien, et le coach se tait jusqu'au lendemain.
2. ★ **L'habitude.** Après un « Petite pause » accepté : « En faire une habitude ? »,
   choisir un moment, enregistrer. La carte « Vos habitudes » apparaît dans les statistiques.
3. ★ **Suivi médical.** Réglages › Pourquoi HydroBar : avec un suivi médical, plus aucun
   conseil, et le réglage « Coach » l'explique.
4. **Caféine.** Noter un café : la ligne de caféine sous le journal, et sa fiche au toucher.
5. **Couper.** Réglages › Coach : éteint, plus de conseil. Un conseil refusé trois fois de
   suite s'arrête ; « Rallumer » le ramène.
6. **Les fiches.** En ouvrir trois, dont une source sur le web.

## Mac

1. ★ **Le popover s'ouvre et se ferme** comme avant. Sans conseil, aucun vide sous
   « Maintenir pour ajouter ».
2. ★ **La plaque** arrive sous ce bouton : ni l'anneau, ni les touches, ni le bouton ne
   bougent. « Boire … » ajoute un seul verre, même en double-clic.
3. ★ **L'éditeur du moment** remplace le contenu du popover, sans fenêtre. Entrée
   enregistre, Échap annule. À vérifier : Échap ne doit pas aussi fermer le popover.
4. **La touche proposée** (« Remplacer … ») est maintenant sous le bouton, jamais en même
   temps qu'un conseil.
5. **La caféine** sous le journal déplié : le ⓘ ouvre la fiche, et le popover reste ouvert.
6. **Statistiques › Vos habitudes** : « Modifier » ouvre l'éditeur, puis on revient au même
   endroit.
7. **Réglages › Hydratation › Coach** : éteindre, rallumer.
8. **VoiceOver et « Réduire les animations »** : la plaque se lit titre puis phrase, le ✕ dit
   « Non merci », et rien ne glisse.

## Les deux ensemble

- ★ Éteindre le coach sur l'iPhone l'éteint sur le Mac. Un conseil refusé sur l'un ne revient
  pas sur l'autre le même jour.
- Un moment écrit à la main (« Autre moment ») garde son texte sur l'appareil où il est
  écrit : l'autre ne reçoit que l'heure.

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
  (`Coach`, `CoachLog`, `CoachPlateState`, `PopoverPlateState`, `HabitCue`, `HabitCueDraft`,
  `Caffeine`) ;
- rejouer `src/scripts/check-core-standalone.sh`, que la branche de la montre modifie ;
- ajouter ce document au tableau de `docs/README.md`, à côté de `TESTFLIGHT_WATCH.md`. Il n'y
  est pas encore, pour ne pas créer un conflit de plus.
