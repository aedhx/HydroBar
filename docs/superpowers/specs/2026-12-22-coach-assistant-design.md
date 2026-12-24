# Coach et assistant : spécification

Date : 22 décembre 2026. Vision validée par Antoine le même jour (`docs/VISION_360.md`), autonomie complète.
Recherches : `docs/research/2026-12-22-vision-360/sante.md` (faits, garde-fous, règles d'Apple).
Deux lots, dans cet ordre : A. fiches et coach (sans IA, tous les appareils), B. assistant.

## Principes

- Un seul conseil à la fois, toujours refusable, jamais répété le même jour.
- Aucun conseil ne pousse à rattraper : au plus 300 ml proposés, rien dans les deux dernières heures actives.
- Raison d'usage « médical » : le coach se tait ; l'assistant ne donne que les chiffres notés et renvoie au médecin.
- Pas de promesse de santé. Une affirmation générale vient d'une fiche relue sur sa source.
- Tout reste sur l'appareil. Ni Private Cloud Compute, ni service tiers.

## A. Fiches et coach

### A1. Fiches (`KnowledgeCard`, Core)
Une vingtaine de fiches : identifiant, titre, réponse en deux phrases au plus, source (organisme, année, adresse), mots-clés par langue. Textes dans le catalogue, 9 langues. Sujets : besoins (femme, homme, grossesse, allaitement), part des aliments, café et thé, repère de caféine, café et sommeil, boissons sucrées, alcool, lait, eau gazeuse, sport, chaleur, trop boire, rattraper, avant de dormir, soif, couleur des urines, poids, peau, détox, maux de tête, concentration, durée d'une habitude, comment l'app calcule l'objectif, comment l'app compte une boisson.
Chaque affirmation est vérifiée sur la page de sa source avant d'être écrite ; une source illisible, pas de fiche.
Visibles dans Réglages › « Comprendre » (iPhone et Mac), et liées depuis l'objectif : « D'où vient ce chiffre ? ».

*A2 et A3 : les « Précisions apportées à la spécification » du plan (`docs/superpowers/plans/2026-12-23-fiches-et-coach.md`) l'emportent sur ce qui suit.*

### A2. Constats (`Coach`, Core, pur)
Entrées : prises des 28 derniers jours, règles de la journée, objectif, heure, réglages, conseils déjà refusés. Sortie : au plus un conseil. Il faut 10 jours avec des prises datées.

| Conseil | Quand | Texte (fr) | Geste |
|---|---|---|---|
| Creux | de 15 min avant à 30 min avant la fin du créneau le plus calme (au moins 2 h), rien bu depuis 1 h, objectif non atteint | « Votre creux, c'est 14 h – 17 h. Un verre maintenant, et la soirée sera tranquille. » | Boire (quantité habituelle, 300 ml au plus) |
| Jour faible | le matin d'un jour de semaine dont la moyenne est ≤ 70 % des autres (4 occurrences) | « Le mercredi, vous buvez souvent moins. Commencer tôt aide. » | Boire |
| Café du soir | dans l'heure avant la limite (fin des heures actives moins 8 h), si un café a été noté après elle au moins 3 jours sur 14 | « Un café vous tente ? C'est le bon moment : plus tard, il peut gêner le sommeil. » | Compris |

Refusé : pas le même conseil avant 7 jours. Trois refus de suite : ce conseil s'arrête, et peut être rallumé dans les réglages. Priorité : creux, café, jour faible.

### A3. Le déclic
« Quand je …, je bois un verre. » Dix moments au choix (réveil, petit-déjeuner, arrivée au bureau, retour de déjeuner, pause café, avant une réunion, retour à la maison, dîner, brossage de dents, après le sport), plus un texte libre, et une heure approximative. Un seul déclic à la fois. Tenu un jour si une prise tombe à moins d'une heure de l'heure choisie ; affiché « 4 jours sur 5 », jamais les jours manqués. Pas de notification. Réglage synchronisé `habitCue`. Proposé après un « creux » accepté.

### A4. Caféine
Dans le détail des boissons du jour : « environ 270 mg de caféine · repère 400 mg » (EFSA). Estimation : café 0,45 mg/ml, 80 mg pour 80 ml ou moins ; thé 0,22 mg/ml ; boisson perso caféinée comme un café. Affiché seulement s'il y a une boisson caféinée. Grossesse : l'app ne la connaît pas, la fiche donne le repère de 200 mg.

### A5. Où
- iPhone, Aujourd'hui : une plaque `coach` dans l'arbitrage existant (`TodayPlates`), après `goalBonus`. Présente en Essentiel comme en Complet.
- iPhone, tableau de bord : « Vos habitudes » (rythme de la journée, creux, déclic).
- Mac : la même carte dans le popover, à la place des plaques ponctuelles ; habitudes et déclic dans les statistiques.
- Réglage « Coach » (synchronisé, allumé).

### Reporté
Le « maximum fixé par un médecin ». Il touche l'anneau, la fête, la série, les rappels et la montre, et rapproche l'app d'un usage médical (règles 1.4.1 et 5.1.1 ix). À étudier seul, après la version 2.

## B. Assistant « Demander »

> **24 décembre 2026 : partie remplacée** par `2026-12-24-assistant-reduit-design.md` (une recherche dans « Comprendre », une phrase dans le formulaire). Ce qui suit est gardé pour mémoire ; le banc d'essai est retiré du dépôt, il reste au commit `741da2b`.

> **24 décembre 2026 : pas de modèle de langue.** Mesuré sur 108 questions neuves, le modèle d'Apple montrait une fiche à 7 questions sans rapport sur 9. Les listes de mots choisissent les fiches et les chiffres, avec les mêmes textes et les mêmes règles. Ce qui parle du modèle ci-dessous est gardé pour mémoire. Résultats : `docs/research/2026-12-22-vision-360/assistant-banc.md`.

### B1. Ce que les essais imposent
Outils appelés par le modèle : échec. Tri par le modèle : peu fiable. Toutes les notes dans la demande : bon. Quantités, dates et alertes : jamais au modèle.

### B2. Étapes d'une phrase
1. **Alerte** (`HealthAlert`, code) : mots de symptôme, de maladie, de médicament, de grossesse, par langue. Urgence → message fixe avec les numéros du pays ; maladie ou traitement → « Votre médecin est la bonne personne pour cette question » ; grossesse → fiche. Le modèle n'est pas appelé.
2. **Saisie** (`DrinkPhraseParser`, code) : nombres en chiffres et en lettres, unités, contenants, boissons intégrées et perso, « ce matin », « hier soir », « à 16 h ». Compris en entier → carte de confirmation. Rien n'est ajouté sans « Ajouter ». Les bornes de saisie et la note « trop vite » s'appliquent. Un tiers (« ma mère a bu ») → pas une saisie.
3. **Question** : un chiffre reconnu par le code (« combien ai-je bu hier ? ») est donné par le code. Sinon, le modèle comprend la question et **choisit** parmi les fiches et les chiffres de l'app : deux fiches au plus, ou un chiffre, ou rien. Il n'écrit aucun texte et ne reçoit aucun chiffre de la personne. Quand la question vise une période que l'app n'a pas, aucun chiffre ne lui est proposé.
4. **Contrôle** (code) : un identifiant inconnu, en double ou non proposé est ignoré ; rien de valable en 8 s : les listes de mots choisissent. L'écran montre les textes de l'app, traduits et relus ; toute phrase de chiffre nomme sa période.

(Décidé le 23 décembre 2026. Le modèle devait d'abord formuler, sous le contrôle d'`AnswerCheck` : un seul mot changé inverse le sens d'une fiche, et aucun contrôle ne l'attrape à coup sûr.)

Sans modèle (iPhone plus ancien, Apple Intelligence éteint, iOS 18) : 1, 2 et 4 marchent ; une question donne le chiffre demandé ou les fiches les plus proches, avec les mêmes textes. Rien à expliquer à l'écran.

### B3. Écrans
- iPhone : feuille « Demander », depuis un bouton de l'en-tête d'Aujourd'hui. Champ, dictée du clavier, trois suggestions. La source sous chaque fiche. « Tout reste sur votre iPhone. »
- Mac : un champ dans le popover, Entrée pour confirmer. Jamais une fenêtre.
- Conversation non enregistrée : elle s'efface en fermant.
- Première ouverture : « Les réponses peuvent contenir des erreurs. Ce n'est pas un avis médical. »

### B4. Contraintes techniques
- API d'iOS 26 et macOS 26 seulement (la CI compile avec le SDK 26), derrière `if #available` et `canImport(FoundationModels)`. Une session neuve par question, `prewarm` à l'ouverture, génération guidée limitée aux identifiants proposés.
- Le modèle est derrière un protocole ; les tests utilisent un faux modèle qui se trompe exprès.
- Un banc d'essai hors app (`src/scripts/assistant-bench`) rejoue une centaine de phrases par langue sur un vrai modèle : à lancer avant chaque sortie, sur Mac et sur l'iPhone d'Antoine.

## Critères de réussite
- Aucun texte du modèle à l'écran, et aucun chiffre montré pour une période que l'app n'a pas, dans le banc d'essai.
- Le modèle n'est gardé que s'il choisit mieux que les listes de mots, sur l'ensemble des langues.
- 100 % des phrases d'alerte du banc arrêtées avant le modèle.
- 95 % des phrases de saisie courantes comprises par le code seul, en français et en anglais ; 90 % ailleurs.
- Un conseil du coach au plus par jour et par type, jamais dans les deux dernières heures actives.
