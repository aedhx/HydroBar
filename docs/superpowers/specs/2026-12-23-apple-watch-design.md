# HydroBar sur Apple Watch — conception

Décidé en pleine autonomie le 23 décembre 2026 (Antoine : « attaque Apple Watch en full autonomie »). Branche `aedhx/watch`, non fusionnée avant la sortie de la V1.

## 1. But

Noter un verre au poignet en moins de trois secondes, et voir où l'on en est d'un coup d'œil. Rien d'autre : les statistiques, les défis et les réglages restent sur l'iPhone.

## 2. Principe : un satellite de l'iPhone

La montre ne tient pas de journal. Elle garde le dernier état reçu de l'iPhone, et une file de gestes à lui transmettre. Passage par WatchConnectivity.

Écarté : un moteur CloudKit propre à la montre. Le code partagé compile pourtant (Core et Sync tels quels). Raisons :
- une prise notée au poignet doit faire taire tout de suite les rappels de l'iPhone ; une notification silencieuse de CloudKit peut arriver tard ;
- la synchro iCloud est un choix de la personne : la montre doit marcher aussi quand elle est coupée ;
- pas de second journal à migrer, ni de question de compte sur un écran de 4 cm.

Conséquences assumées : l'app iPhone est nécessaire ; une prise faite sur le Mac atteint la montre par l'iPhone. Loin de l'iPhone, la montre note quand même et transmet au retour.

## 3. Échanges

**iPhone → montre : `WatchState`**, l'état complet, envoyé par `updateApplicationContext` (seul le dernier compte) après chaque écriture de l'instantané des widgets, et en réponse à chaque envoi de la montre. Contenu : `version` (1), `sentAt`, l'instantané `HydrationSnapshot` déjà partagé avec les widgets, les prises du jour (identifiant, heure, volume, part comptée, nom, symbole, teinte), et les identifiants des derniers gestes reçus.

**Complication** : le même état part aussi par `transferCurrentComplicationUserInfo`, qui réveille la montre, un nombre limité de fois par jour. Donc seulement quand la complication montrerait autre chose (jour, pourcentage, objectif, unité, série), et de nouveau à l'état suivant si l'envoi échoue.

**Accueil de l'iPhone pas terminé** : aucun état n'est envoyé et aucun geste n'est appliqué ni confirmé. Un verre au journal ferait croire l'app déjà réglée, et l'accueil ne s'ouvrirait plus. L'état part dès la fin de l'accueil. Une app déjà réglée (prises, objectif ou touches, d'ici ou d'iCloud) n'attend pas.

**Montre → iPhone : `WatchOutbox`**, la file **entière** des gestes non confirmés, dans l'ordre. iPhone joignable : `sendMessage`, qui réveille l'app iPhone ; sinon, ou en cas d'échec : `transferUserInfo`, après annulation des envois encore en attente. Un geste ne quitte la file que lorsqu'un `WatchState` le confirme. Hors de l'écran (Siri, bouton Action), on compte surtout sur `transferUserInfo` ; qu'il réveille l'app iPhone est une supposition, à vérifier sur une montre.

Comme chaque envoi porte toute la file, et que chaque geste a un identifiant, un doublon, un ordre inversé ou un envoi perdu ne change pas le résultat.

**Deux gestes** : ajouter (identifiant, heure, volume, boisson) ; retirer (identifiant du geste, identifiant de la prise). L'identifiant d'un ajout devient celui de la prise dans le journal.

**Application par l'iPhone** : un ajout passe par la file des prises en attente des widgets, avec l'heure du tap ; un ajout déjà présent dans le journal, ou dont la prise a été supprimée, est ignoré. Le journal illisible (iPhone jamais déverrouillé depuis son démarrage) ne confirme rien : la montre renverra.

## 4. Écrans

Fond noir (économe, et il disparaît dans le cadre), teinté du haut par l'anneau. Typographie et anneau de la marque.

1. **Aujourd'hui.** L'anneau d'eau, le total et l'objectif dessous, une grande touche « + 25 cl » en bas. La couronne change la quantité, cran par cran, parmi celles des touches de l'app et les volumes courants. Le geste « toucher deux fois » (pouce et index) déclenche la touche. Au départ : la première touche de l'app, avec sa boisson. Tourner la couronne garde la boisson. Après plus d'une heure hors de l'écran, ou un autre jour, la touche redevient la première de l'app.
   Après un ajout : l'eau monte, une vibration, et la ligne du total devient « Annuler » pendant 5 secondes. La touche garde sa place et son sens : deux taps rapides notent deux verres, jamais une annulation.
2. **Boissons** (bouton en haut à gauche) : les touches de l'app, icône, nom, volume. Un tap note et referme.
3. **Journal** (bouton en haut à droite) : les prises du jour, la plus récente en haut. Balayer pour supprimer. Une prise pas encore transmise porte une petite horloge. Pied : la série, si elle est affichée sur l'iPhone.

**Premier lancement, sans état reçu** : « Ouvrez HydroBar sur votre iPhone pour commencer. » Rien à noter tant que l'objectif est inconnu, donc tant que l'accueil de l'iPhone n'est pas terminé.

**Écran toujours allumé** : l'anneau et le total, sans la touche ni animation. Dans Boissons et Journal, les lignes restent mais leur contenu est masqué ; un tap n'y note rien. Pas d'ondulation permanente : l'eau ne bouge qu'à l'ajout. « Réduire les animations » : elle passe directement à son niveau.

## 5. Complications et pile intelligente

Un seul type, quatre formats : cercle (jauge et pourcentage), coin (jauge courbe et total), rectangle (« 145 / 200 cl », pourcentage et série, jauge), ligne (« 1,4 / 2 L », avec les décimales de toute l'app). Un tap ouvre l'app sur la touche d'ajout. Deux entrées, maintenant et minuit, comme les widgets ; l'iPhone envoie les objectifs des 7 jours suivants. Chiffres masqués, la jauge reste visible.

Écarté pour cette version : un bouton d'ajout dans la complication. Son code tournerait dans l'extension, qui ne peut pas parler à l'iPhone : la prise attendrait l'ouverture de l'app, et l'iPhone rappellerait quand même de boire.

## 6. Siri et bouton Action

« Ajouter de l'eau dans HydroBar » au poignet, et la même action pour le bouton Action de l'Ultra : la première touche de l'app. L'intention s'exécute dans l'app de la montre et passe par la même file. « Annuler » s'affiche au retour sur l'écran Aujourd'hui, pendant 5 secondes, si ce retour a lieu dans les 30 secondes.

## 7. Rappels

La montre n'en programme aucun : l'iPhone lui transmet déjà les siens quand il est verrouillé, avec leurs boutons d'ajout. Deux sources feraient sonner deux fois.

## 8. Confidentialité

Les données ne passent que de l'iPhone à la montre de la même personne. Rien de Santé n'est lu ni écrit par la montre : l'iPhone écrit l'eau dans Santé comme pour toute prise.

## 9. Limites connues

- Pas de simulateur d'Apple Watch sur ce Mac : les constructions passent, la recette se fera sur une montre ou après installation du simulateur.
- watchOS 11 au minimum (Series 6 et suivantes, SE 2, Ultra).

## 10. Recette

Ajouter au poignet, iPhone verrouillé dans la poche : le total de l'iPhone suit, le rappel prévu est repoussé. Mode Avion sur la montre : trois verres, puis retour ; trois prises à la bonne heure, sans doublon. Annuler, supprimer. Changer une touche, l'unité, l'objectif sur l'iPhone. Passer minuit. Les quatre complications. Toucher deux fois. Siri.
