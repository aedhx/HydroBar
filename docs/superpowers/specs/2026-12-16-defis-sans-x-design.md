# HydroBar : défis « sans X » et traits des boissons

Date : 16 décembre 2026. Branche : `aedhx/ios-sensations` (au-dessus de `a798d6b`). iPhone **et** Mac. Décidé par Antoine le 16 décembre : quatre nouveaux défis d'une semaine sur ce qu'on boit, et des traits « caféinée », « sucrée », « alcoolisée » sur les boissons. Les choix faits à la rédaction sont listés au § 9.

## 1. En bref

- Quatre défis de plus, du même système et du même ton calme (7 jours, réussis à 5 jours sur 7 : `Challenge.length`, `Challenge.successDays`) : **« Sans soda »**, **« Moins de sucre »**, **« Café plafonné »** (au plus 2 boissons caféinées par jour), **« Sans alcool »**.
- Chaque boisson porte des **traits** : caféine, sucre, alcool. Ceux des boissons intégrées sont fixes ; ceux d'une boisson perso se choisissent dans l'éditeur, sur l'iPhone comme sur le Mac. Ils se synchronisent et passent par l'export et l'import.
- « Moins de café l'après-midi » lit désormais les traits : une boisson perso marquée « Caféine » compte (§ 5).
- Les listes de défis passent en deux groupes : **« Votre rythme »** (5 défis) et **« Ce que vous buvez »** (5 défis).

## 2. Les traits des boissons

**Modèle (Core, pur).** `DrinkTraits` (nouveau, `HydroBarCore/DrinkTraits.swift`) est un `OptionSet` sur un entier : `caffeinated` (1), `sugary` (2), `alcoholic` (4). `DrinkKind` gagne `var traits: DrinkTraits = []`. Un masque de bits plutôt qu'un tableau de chaînes : il se code en un seul nombre (fichier JSON et champ de synchro), dans un ordre stable, et un bit inconnu (écrit par une version plus récente) est gardé tel quel.

**Boissons intégrées (fixes).**

| Boisson | Traits |
|---|---|
| Café, Thé / Infusion | Caféine |
| Jus, Soda | Sucre |
| Eau, Eau gazeuse, Lait, Soupe / Bouillon | aucun |

- **Le soda n'est pas caféiné.** Beaucoup de sodas ne le sont pas. « Café plafonné » et « Moins de café l'après-midi » parlent de café et de thé, et la règle déjà connue des utilisateurs dit « ni café ni thé ». Un cola se crée en boisson perso, marquée « Caféine » et « Sucre ».
- **Le thé reste caféiné**, infusion comprise, comme avant (`caffeinatedDrinks = ["coffee", "tea"]`). Qui boit surtout des infusions crée une boisson perso « Infusion » sans trait.
- **Aucune boisson intégrée n'est alcoolisée** : la décision du sous-projet 2 (pas d'alcool dans le catalogue) tient. L'alcool passe par les boissons perso.

**Lecture.** `DrinkCatalog.traits(of: drinkID, custom:)` passe par `DrinkCatalog.resolve` : `nil` (l'eau) et un identifiant inconnu n'ont aucun trait ; une perso archivée garde les siens pour ses prises passées. Les traits sont lus **au moment du calcul**, jamais figés dans la prise (contrairement au coefficient, § 9 point 7).

**Fichier local, export et import.** `DrinkKind` se décode à la main : `traits` absent (fichiers d'avant) ou illisible donne « aucun trait », sans jamais faire perdre la boisson. Sans trait, rien n'est écrit : le fichier d'une boisson sans trait est identique à celui d'avant. Une version précédente lit un fichier récent sans erreur : le décodage synthétisé ignore les clés inconnues. La sauvegarde JSON (`DataPortability.backupJSON`, `readBackup`) garde les traits ; le CSV ne change pas.

**Fusion.** Deux versions d'une boisson à la même date de modification se départagent par `IntakeLog.tieKey`. Les traits y entrent, seulement s'il y en a : la clé d'une boisson sans trait reste celle des versions précédentes.

## 3. Les quatre défis, et la règle commune

Nouveaux cas de `ChallengeID` : `coffeeCap`, `noSoda`, `lessSugar`, `noAlcohol`. Les valeurs brutes sont synchronisées et ne changeront plus.

| Défi | Une prise interdite | Un jour réussi |
|---|---|---|
| Sans soda (`noSoda`) | le soda intégré (`soda`) | aucun soda |
| Moins de sucre (`lessSugar`) | toute boisson « Sucre » (soda, jus, perso) | aucune |
| Café plafonné (`coffeeCap`) | toute boisson « Caféine » | au plus 2 (`Challenge.caffeineCap`) |
| Sans alcool (`noAlcohol`) | toute boisson « Alcool » (perso) | aucune |
| Moins de café l'après-midi (existant) | « Caféine » après 14 h | aucune |

**« Sans soda » vise le soda intégré**, et lui seul : aucun trait ne dit « soda ». Un cola perso compte pour « Moins de sucre » (et pour « Café plafonné » s'il est marqué « Caféine »).

**Un jour sans aucune prise ne compte pas.** Il faut au moins une prise réelle dans la journée (hors journées reprises de la v1), sinon ne pas ouvrir l'app « gagnerait ». C'est déjà la règle de « Moins de café l'après-midi » et de « Pas de rattrapage le soir » (`!events.isEmpty`), et leur texte le dit : « avec au moins une prise dans la journée ». Les nouveaux défis disent la même chose.

**Jugés en fin de journée.** `waitsForEndOfDay` vaut vrai pour les cinq défis sur ce qu'on boit : une prise plus tardive peut encore défaire la journée. Le jour reste « En cours » jusqu'à la fin des heures actives, puis il est validé. Un écart dans la journée ne se signale pas en direct : le jour reste « En cours » jusqu'à minuit, puis devient neutre (« Non compté ») ; jamais de rouge. Comme aujourd'hui, une prise entre la fin des heures actives et minuit compte encore pour le jour.

**`canStillSucceed`.** Vrai tant que la limite tient : aucune prise interdite (au plus 2 caféinées pour « Café plafonné »). Une prise d'eau suffit ensuite à valider le jour.

**`startDay`.** Lancé après un écart du jour (un soda déjà bu, un troisième café), le défi commence **demain** : « Commence demain », comme « Un verre au réveil » lancé trop tard. Sans écart, il commence aujourd'hui, même tard le soir.

**Code.** Les cinq règles vont dans `HydroBarCore/Challenge+Drinks.swift` (nouveau) : `offending` (les prises qui comptent contre le défi), `isWithinDrinkLimit`, `isDrinkRuleMet`. `Challenge.isMet` et `canStillSucceed` y renvoient les cinq cas : leur complexité reste sous le seuil de SwiftLint. `DayContext` gagne `customDrinks`, rempli depuis `log.customDrinks` par `evaluate` et `startDay` : aucune signature publique ne change.

## 4. Les listes de défis

**Ordre** (l'ordre des cas de `ChallengeID`, donc de `allCases`) :
1. *Votre rythme* : Un verre au réveil, De l'eau d'abord, Réparti sur la journée, Pas de rattrapage le soir, 5 jours réguliers ;
2. *Ce que vous buvez* : Moins de café l'après-midi, Café plafonné, Sans soda, Moins de sucre, Sans alcool.

« 5 jours réguliers » remonte d'un rang pour que les deux cafés se suivent. `ChallengeID.isAboutDrinks`, `ChallengeID.rhythm` et `ChallengeID.drinks` donnent les groupes.

**iPhone** (Réglages › Défis, et la feuille « Choisir un défi ») : deux sections à en-tête, « Votre rythme » et « Ce que vous buvez ». Le pied « Un défi à la fois… » passe sous la seconde.
**Mac** (carte Défis de Réglages › Hydratation) : une seule carte, avec deux lignes de titre de groupe (sans contrôle). **Popover Mac** : le menu « Choisir un défi » / « En choisir un autre » a deux sections titrées.

**Textes** (anglais, la clé ; français ; les 7 autres langues dans le plan) :

| Défi | Nom | Règle |
|---|---|---|
| `coffeeCap` | Capped Coffee · Café plafonné | « Au plus 2 cafés, thés ou autres boissons caféinées, avec au moins une prise dans la journée. » |
| `noSoda` | No Soda · Sans soda | « Aucun soda, avec au moins une prise dans la journée. » |
| `lessSugar` | Less Sugar · Moins de sucre | « Ni soda, ni jus, ni autre boisson sucrée, avec au moins une prise dans la journée. » |
| `noAlcohol` | No Alcohol · Sans alcool | « Aucune boisson alcoolisée, avec au moins une prise dans la journée. » |
| `lessAfternoonCoffee` | inchangé | **nouvelle règle** : « Ni café, ni thé, ni autre boisson caféinée après 14 h, avec au moins une prise dans la journée. » |

Le plafond 2 vient de `Challenge.caffeineCap` (interpolé). Le bilan, « Jour 3 sur 7 », VoiceOver et « Réussi 2 fois » ne changent pas : ils sont communs à tous les défis. Les défis n'ont pas d'icône aujourd'hui ; ils n'en reçoivent pas.

**« Sans alcool » sans boisson alcoolisée.** Le défi reste proposé et peut être lancé. Tant qu'aucune boisson perso non archivée n'est marquée « Alcool » (`Challenge.needsDrinkTagHint`), une ligne s'ajoute sous sa règle, dans les listes iPhone et Mac : « Aucune boisson ne contient encore d'alcool : activez « Alcool » en créant ou en modifiant une boisson. » Pas dans le menu du popover (des noms seulement), pas dans le détail du défi en cours.

## 5. Changement pour « Moins de café l'après-midi »

Il lit maintenant le trait « Caféine » au lieu de la liste `["coffee", "tea"]`. **À la mise à jour, rien ne change** : aucune boisson perso n'a encore de trait, et le café et le thé intégrés restent caféinés. Dès qu'une boisson perso est marquée « Caféine », ses prises après 14 h comptent. Les traits étant lus au calcul, les jours déjà passés de la semaine **en cours** sont recalculés (un jour validé peut redevenir neutre). L'historique des semaines finies, lui, est déjà écrit et ne bouge pas.

## 6. L'éditeur de boisson (iPhone et Mac)

`DrinkEditor` (HydroBarUI, partagé) gagne une section **« Contient »**, juste sous le nom : trois interrupteurs, « Caféine » (`cup.and.heat.waves.fill`), « Sucre » (`cube.fill`), « Alcool » (`wineglass.fill`). Ces symboles existent sur iOS 18 et macOS 15 ; le test `everySymbolShipsWithIOS18AndMacOS15` les vérifie. Pied de section : « Les défis comme « Moins de sucre » ou « Sans alcool » en tiennent compte. » Sous le nom, et non en fin de formulaire : c'est ce qui définit la boisson, et l'indice de « Sans alcool » y renvoie dès la création. Un bit inconnu (version plus récente) n'est jamais effacé par l'éditeur.

Les boissons intégrées ne s'éditent pas. Leurs traits s'affichent dans la liste Réglages › Boissons, sous le coefficient : « Compte pour 80 % · Caféine ». Cela vaut sur les deux plateformes et pour les perso aussi : on comprend pourquoi le thé compte dans « Café plafonné ». La feuille Mac de l'éditeur passe de 600 à 680 pt de haut.

## 7. Synchronisation et versions précédentes

**Boissons.** La fiche `Drink` gagne le champ `traits` (nombre). Il est écrit seulement s'il y a des traits : la fiche d'une boisson sans trait est inchangée. Le décodage accepte une fiche sans le champ, ou avec une valeur illisible (négative, non entière, texte) : aucun trait, la boisson reste. **La version du format (`SyncRecord.currentSchema = 3`) ne change pas** : la monter ferait ignorer *toutes* les fiches (prises comprises) par les versions précédentes. `RecordCodec` efface le champ quand on retire tous les traits (comportement existant pour les champs absents).

**Ce que fait une version précédente** (vérifié dans le code) :
- *Une boisson marquée reçue* : `RecordCodec.decode` ne lit que les champs qu'il connaît (`fieldKeys`) ; `traits` est ignoré, la boisson est gardée.
- *Cette boisson modifiée sur l'ancienne version* : l'envoi part de la fiche connue du serveur et ne touche que ses propres champs. Le champ `traits` n'est pas envoyé, donc il devrait rester sur le serveur. C'est le comportement attendu de CloudKit, à confirmer en recette (`TESTFLIGHT_IOS.md` § 13).
- *Un défi actif inconnu* (`{"id":"noAlcohol",…}`) : `ActiveChallenge.decode` rend `nil` (test existant avec `juggling`). L'ancienne version n'affiche aucun défi et ne plante pas. Elle laisse alors commencer un autre défi, qui remplacerait le nouveau partout (le dernier écrit gagne) : c'est accepté. L'historique garde l'identifiant en chaîne (`ChallengeRecord.id`) : rien ne se perd en réécrivant.
- Le marqueur « fermé » synchronisé et le registre gardés lors du sous-projet 4 concernent l'objectif adaptatif et Santé : rien à faire ici.

**Étape Apple (manuelle).** Dans la console CloudKit, le type `Drink` doit recevoir le champ `traits` (Int64) en développement : il est créé par le premier envoi d'une boisson marquée depuis un build de développement signé, ou à la main. Il faut ensuite **Deploy Schema Changes** vers la production **avant** le build TestFlight ou App Store. Sinon, en production, l'envoi d'une boisson marquée échoue.

## 8. Debug, tests, recette

**Debug.** Rien de nouveau : `-HBChallenge <id>:<jour>` lit déjà la valeur brute, donc `-HBChallenge noAlcohol:3` ou `coffeeCap:0` fonctionnent. `-HBSettings challenges|drinks|newDrink` ouvre les pages. La Kombucha de `-HBDrinks demo` devient « Caféine » (thé fermenté) : la liste des boissons montre un trait sur une perso, et le test d'aller-retour `CKRecord` couvre le champ.

**Tests (Swift Testing) : 715 → 733.**
- Traits : boissons intégrées, lecture par la prise, fichier sans traits ou illisible, bits inconnus gardés, sauvegarde, départage de fusion (+5).
- Synchro : champ seulement s'il y a des traits, version 3, fiche ancienne ou illisible, effacement, champ inconnu ignoré (+3).
- Défis : quatre règles, « Moins de café l'après-midi » avec une perso caféinée (remplace l'ancien test), fin de journée, départ demain, ordre et indice, valeurs brutes, historique et `-HBChallenge` (+8).
- Textes : traits et détail de la liste (+1) ; groupes, indice et règles (+1).

**Visuel.** Simulateur iPhone, en français : Aujourd'hui avec `-HBChallenge noAlcohol:3` (taille normale et accessibility-medium), Réglages › Boissons, l'éditeur, Réglages › Défis. **Pas de capture Mac** : l'app Mac Debug partage les vraies données d'Antoine. Le Mac est couvert par la compilation (Debug, App Store), les tests et la recette.

**Recette.** `docs/TESTFLIGHT_IOS.md` § 13 : deux appareils, l'éditeur, les listes, un écart et le départ du lendemain, le changement de « Moins de café l'après-midi », une version précédente si possible, et l'étape CloudKit.

## 9. Décisions prises à la rédaction

1. **Jour sans prise non compté** pour les cinq défis sur ce qu'on boit, comme les défis existants ; le texte de chaque règle le dit.
2. **Jugés en fin de journée** (`waitsForEndOfDay`). Un jour tenu est validé à la fin des heures actives ; un écart laisse le jour « En cours » jusqu'à minuit, puis neutre, sans signal en direct.
3. **Départ** : demain si un écart a déjà eu lieu aujourd'hui, sinon aujourd'hui.
4. **« Sans soda » = le soda intégré seulement.** Les sodas perso passent par « Sucre ».
5. **Soda non caféiné, thé caféiné**, aucune boisson intégrée alcoolisée.
6. **Plafond de 2** prises caféinées (en nombre de prises, pas en volume), dans une constante.
7. **Traits lus au calcul**, pas figés dans les prises : les figer demanderait un nouveau champ de prise, synchronisé, pour un cas rare. Conséquence : changer les traits d'une boisson recalcule la semaine en cours (§ 5).
8. **Masque de bits** `traits`, absent quand il est vide (fichier et fiche identiques à avant), bits inconnus gardés, version de format inchangée.
9. **Deux groupes** dans les listes, « 5 jours réguliers » remonte d'un rang ; pas d'icônes de défi.
10. **Indice de « Sans alcool »** sous la règle, dans les listes iPhone et Mac seulement, en texte (pas de lien vers l'éditeur).
11. **Section « Contient » sous le nom** dans l'éditeur, et traits visibles dans la liste des boissons des deux plateformes.
12. **Pas de nouvel argument Debug** ; la Kombucha de démonstration devient caféinée.
13. **Noms anglais** : « Capped Coffee », « No Soda », « Less Sugar », « No Alcohol ». Groupes : « Your Rhythm », « What You Drink ».

## 10. Hors périmètre

- Widget, Apple Watch, Raccourcis : aucun trait, aucun nouveau défi ailleurs que dans les listes et cartes existantes.
- Boissons intégrées alcoolisées (bière, vin), traits modifiables pour les intégrées.
- Quantités de caféine, de sucre ou d'alcool (mg, g, unités), écriture de la caféine dans Santé.
- Défi « sans X » où l'on choisit soi-même la boisson ; statistiques par trait.
- Lien direct de l'indice vers l'éditeur ; indice dans le détail du défi en cours.
- Signal en direct d'un écart (le jour reste « En cours » jusqu'à minuit).
- Icônes de défis.
- Limite connue : un appareil mis à jour après qu'une boisson a été marquée ne reçoit pas la marque (la fiche n'a pas changé sur le serveur) ; la modifier sur cet appareil enverrait des traits vides et effacerait la marque partout. Mettre tous les appareils à jour avant de marquer.
