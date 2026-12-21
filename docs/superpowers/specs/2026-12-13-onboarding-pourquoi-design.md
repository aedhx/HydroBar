# Mini-accueil « Qu'est-ce qui vous amène ? » — design

Date : 13 décembre 2026 · Branche : `aedhx/ios-onboarding-why`, créée depuis `aedhx/ios-gamification` après son rebase sur `aedhx/ios-site-identity`. Ordre de fusion : site-identity → gamification → onboarding-why.

## 1. But

Demander en un tap pourquoi la personne utilise HydroBar. La réponse :
1. préremplit les étapes suivantes de l'accueil ;
2. est rappelée ensuite, dans la feuille Série, sous le médaillon de jalon et dans les Réglages.

Une question dont la réponse ne change rien serait une friction gratuite. Ce n'est donc pas le cas ici.

## 2. Décisions validées

- La réponse sert à régler l'app **et** à la rappeler ensuite.
- 5 raisons, **un seul choix**, plus un bouton « Passer ».
- L'étape est la **première** de l'accueil, qui passe de 3 à 4 étapes, sur iPhone **et** sur Mac.
- Les personnes qui ont déjà passé l'accueil voient une **carte unique sur Aujourd'hui** (iPhone seulement). Leur réponse ne change aucun réglage et sert seulement au rappel.
- Aucune statistique, rien n'est envoyé. Pas de synchronisation iPhone/Mac : chaque appareil a sa raison.

## 3. Les raisons et leurs effets

| `UsageReason` | Libellé (fr) | Suggestion d'objectif (étape 2) | Rappels (étape 4) | Série à la fin de l'accueil | Phrase de rappel (fr) |
|---|---|---|---|---|---|
| `forget` | J'oublie de boire | poids × 30 ml | recommandés | inchangée | Vous vouliez ne plus oublier de boire. |
| `habit` | Je veux prendre l'habitude | poids × 30 ml | recommandés | inchangée | Vous vouliez en faire une habitude. |
| `active` | Je fais du sport ou il fait chaud | poids × 30 ml **+ 500 ml** | inchangé | inchangée | Vous vouliez bien boire les jours de sport ou de chaleur. |
| `medical` | Je suis les conseils de mon médecin | **aucune** : la suggestion d'après le poids est remplacée par « Utilisez l'objectif donné par votre médecin. » | inchangé | inchangée | Vous suivez l'objectif de votre médecin. |
| `track` | Je veux juste voir ce que je bois | poids × 30 ml | rien de recommandé | **masquée** (`showStreak = false`) | aucune |

Règles :
- **« Recommandés »** désigne seulement une mention « Recommandé pour vous » à côté de l'interrupteur de l'étape 4. On n'active **jamais** les rappels à la place de la personne : l'autorisation iOS/macOS ne se demande qu'à son geste, comme aujourd'hui.
- **Les + 500 ml** restent une suggestion. La personne l'applique ou non. Le résultat passe par le même arrondi aux 50 ml et les mêmes bornes que `GoalSuggestion.goalMl`. La valeur rejoint la liste des seuils à faire valider médicalement, avec les seuils de la note de sécurité.
- **Avis médical** : on ne propose aucun calcul et on ne pousse jamais à boire plus.
- **Masquer la série** (`track`) s'applique au moment de « Terminer », jamais au simple tap sur la raison. Revenir en arrière et changer de raison reste donc sans effet de bord.
- **« Passer »** : aucune raison n'est enregistrée et la carte ne sera jamais proposée.
- **Changer la raison dans Réglages** ne modifie que la phrase de rappel, jamais les réglages.

## 4. Données (Core, pur, testé)

- `enum UsageReason: String, CaseIterable, Codable { case forget, habit, active, medical, track }` dans `HydroBarCore/UsageReason.swift`. Chaque cas porte :
  - `suggestsReminders: Bool` ;
  - `hidesStreak: Bool` ;
  - `offersWeightSuggestion: Bool` ;
  - `goalSuggestionExtraMl: Double`.
- `UsageReason.goalSuggestion(forWeightKg:) -> Double?` : applique le supplément éventuel, puis arrondit aux 50 ml et borne comme `GoalSuggestion.goalMl`. Elle renvoie `nil` pour `medical` ou pour un poids invraisemblable.
- `UsageReasonStore` (`UserDefaults.standard`) stocke deux clés :
  - `usageReason` : la valeur brute, absente si aucune raison n'a été choisie ;
  - `usageReasonAsked` : `true` dès que la question a reçu une réponse, a été passée ou a été écartée.
- `UsageReasonCard.isNeeded(onboardingCompleted:reason:asked:) -> Bool` vaut `onboardingCompleted && reason == nil && !asked`.
- Les textes (libellé, phrase de rappel) vivent dans HydroBarUI, pas dans Core : le catalogue de chaînes est dans HydroBarShared.

## 5. Écrans

### Accueil, étape 1 « Qu'est-ce qui vous amène ? » (iPhone et Mac)
- Le sous-titre dit à quoi sert la réponse : « Votre réponse prépare les étapes suivantes. Vous pourrez la changer dans Réglages. »
- Les 5 raisons sont des boutons de sélection pleine largeur. Le bouton choisi est marqué, et VoiceOver l'annonce comme sélectionné.
- « Suivant » reste actif sans choix. Il équivaut alors à « Passer », que l'on affiche à la place de « Suivant » tant que rien n'est choisi.
- Sur iPhone, l'étape suit la mise en page des autres étapes (`stepLayout`) et l'anneau de progression passe à 4 quarts. Sur Mac, c'est une liste de choix dans la fenêtre 440 × 400, avec 4 points d'étape.
- Le debug `-HBOnboardingStep 1…4` continue de fonctionner.

### Étapes suivantes
- **Objectif** : la suggestion tient compte de la raison. Pour `medical`, la carte de suggestion est remplacée par la note sur le médecin.
- **Rappels** : la mention « Recommandé pour vous » s'affiche pour `forget` et `habit`.
- **Terminer** : la raison est enregistrée, `usageReasonAsked` passe à vrai, et `showStreak` passe à faux pour `track`.

### Carte pour les personnes déjà installées (iPhone)
- Elle apparaît dans la colonne d'Aujourd'hui, au même endroit que `PresetSuggestionBanner` et dans le même style.
- Titre « Qu'est-ce qui vous amène ? », puis les 5 raisons en boutons compacts, puis « Plus tard ».
- Un tap sur une raison l'enregistre, fait disparaître la carte, et ne touche à aucun réglage, y compris pour `track`.
- « Plus tard » marque la question comme posée. La carte ne revient plus ; la raison reste modifiable dans Réglages.

### Rappel
- **Feuille Série** : la phrase de rappel s'affiche sous le texte d'explication, si une raison existe et qu'elle a une phrase.
- **Médaillon de jalon** : la même phrase s'affiche sous le titre du jalon. Elle ne figure pas sur l'image partagée.
- **Réglages iPhone** (section Hydratation) **et Mac** (page Hydratation) : un sélecteur « Pourquoi HydroBar », avec les 5 raisons et « Non précisé ».

## 6. Textes

- La source est en anglais. Les traductions couvrent de, es, fr, it, ja, nl, pt et zh-Hans, au vouvoiement en français. Les ajouts au catalogue sont purement additifs.
- Libellés sources :
  - « I forget to drink »
  - « I want to build a habit »
  - « I exercise or it's hot »
  - « I follow medical advice »
  - « I just want to see what I drink »
  - « What brings you here? »
  - « Skip »
  - « Recommended for you »
  - « Use the goal your doctor gave you. »
  - « Why HydroBar »
  - « Not specified »
  - « Later »
  - les quatre phrases de rappel.

## 7. Hors périmètre

- Aucune statistique sur les raisons.
- Pas de synchronisation.
- Pas de bouton « réappliquer les réglages suggérés ».
- Pas de carte sur Mac.
- Pas de second questionnaire (âge, poids enregistré, etc.).

## 8. Tests

- **Core** :
  - la correspondance raison → effets ;
  - `goalSuggestion` (supplément, arrondi, bornes, `medical` → `nil`) ;
  - `UsageReasonCard.isNeeded` ;
  - l'aller-retour du store, y compris une valeur brute inconnue → `nil`.
- **Manager** : terminer l'accueil avec `track` masque la série ; avec les autres raisons, `showStreak` ne change pas.
- **Captures fr, iPhone 18 Pro Max** : étape 1 sans choix et avec un choix, étape objectif en `medical`, carte sur Aujourd'hui, feuille Série avec la phrase de rappel. Plus le build Mac.
