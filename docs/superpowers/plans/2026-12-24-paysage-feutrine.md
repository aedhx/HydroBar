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
### Task 4: Mac (carte dans les statistiques, Partager, Copier l'image)
### Task 5: Rivière, mer, jardin
### Task 6: Fin de mois, carte à partager, recette `docs/TESTFLIGHT_PAYSAGE.md`

Les tâches 3 à 6 sont détaillées après l'avis d'Antoine sur la montagne ; les § 5 à 8 de la spécification les décrivent déjà.
