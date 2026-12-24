# Paysage en feutrine : plan (lot C de la version 2)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. Steps use checkbox syntax.

**Goal:** chaque journée régulière coud une pièce dans la scène du mois ; à la fin, une carte à partager.
**Spec (elle fait foi):** docs/superpowers/specs/2026-12-23-paysage-feutrine-design.md
**Architecture:** calcul pur dans HydroBarCore ; scènes en SVG converties en JSON embarqué ; rendu par `FeltPiece` et `FeltStitch` ; une image calculée une fois par changement.

## Global Constraints
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. Dossiers synchronisés : ne jamais modifier le pbxproj.
- Fichiers ≤ 600 lignes, types ≤ 400, lignes ≤ 160.
- Rien à stocker ni à synchroniser. Caractère régulier : `StreakEngine.isRegular`, jamais recalculé.
- Aucun manque affiché. Aucune notification. Rien de lié au pack Soutien.
- Textes en 9 langues par src/scripts/add-strings.py ; français : vouvoiement, U+202F avant ; : ? ! %, apostrophe droite.
- Un test qui échoue avant le code. Un commit par tâche, en français. Pas de push.
- iOS 18, macOS 15.1. Mouvement réduit, VoiceOver, AX3, contraste 3:1.

### Task 1: Règles et calcul (Core)
- [ ] `Landscape` : lieu et lumière du mois (12 couples, jamais deux mois de suite au même lieu, décembre-janvier compris), `state(month:history:today:calendar:)` → pièces cousues, pièce du jour, prochaine pièce ; tests du § 8 (mois, minuit, fuseau, objectif modifié, ajout et suppression après coup).
- [ ] Format JSON d'une scène et son décodage ; les identifiants des 31 pièces de la montagne figés par un test. Tant que les trois autres lieux n'existent pas, un mois sans scène ne montre rien (jamais une scène vide).

### Task 2: Outil SVG vers JSON, rendu, et la montagne
- [ ] `src/marketing/scenes/montagne.svg` (31 groupes, rang, rôle de couleur), script de conversion et ses contrôles (§ 4), JSON embarqué sous 60 Ko, trois palettes (matin, plein jour, soir étoilé).
- [ ] `HydroBarUI/LandscapeView.swift` : rendu en image, pièce en pointillés, VoiceOver, contrôles géométriques du § 8.
- [ ] Planche : 1, 6, 15, 22, 31 pièces × 3 lumières, plus un petit format de 160 pt. **Montrée à Antoine avant de dessiner les autres lieux.**

### Task 3: iPhone (feuille Série, carte « Votre paysage », bloc Aujourd'hui, pièce qui se coud)
- Mesurer sur un vrai iPhone la durée du rendu (fil principal, 1 080 px) : à l'ouverture de la feuille Série, au balayage des mois et pendant `LandscapeRenderer.shared.prepare`. Sur le Mac, code optimisé : 0,04 s en moyenne. Si une image se perd, allonger l'attente (`LandscapeRenderer.opening`, 0,5 s) ou alléger le dessin.
- `prepare` : les mois voisins, une fois la feuille posée, dans la tâche de l'écran.
- Sous la scène : « Aujourd'hui : le voilier. À coudre à la moitié de votre objectif. » : aucun pronom, les pièces sont au masculin, au féminin ou au pluriel. De même dans les huit autres langues.
- Le petit bloc d'Aujourd'hui (moins de 210 pt) ne montre pas les pointillés : le contraste n'y tient pas. Le texte nomme la pièce à venir.
- Le mois de la scène est grégorien, le bilan du mois suit le calendrier de l'appareil : les bornes à donner à `Landscape.state` et le titre viennent du mois grégorien (`DayKey.gregorian(like:)`).

- `LandscapeView.swift:56` : garder la demande dans `Rendered` et ne rien refaire si elle est identique (le popover Mac vide le cache à chaque fermeture).
- `LandscapeRenderer.swift:7` : corriger « un seul rendu par scène ». Le petit bloc (sans pointillés) et la feuille Série (avec) en font deux ; le compter dans la mesure sur iPhone.
- `check-core-imports.sh:60` : sans node, échouer quand `CI` est défini, et le montrer dans la sortie de `vert`.

### Task 4: Mac (carte dans les statistiques, Partager, Copier l'image)
- Sur un écran non Retina, le popover (320 px au plus) ne montre pas les pointillés : le texte nomme toujours la pièce à venir.
### Task 5: Rivière, mer, jardin
### Task 6: Fin de mois, carte à partager, recette `docs/TESTFLIGHT_PAYSAGE.md`

Les tâches 3 à 6 sont détaillées après l'avis d'Antoine sur la montagne ; les § 5 à 8 de la spécification les décrivent déjà.
