# « Demander » : listes de mots ou modèle d'Apple ?

Mesuré le 24 décembre 2026 vers minuit, sur un Mac M4 Pro, macOS 27.0.1, après un redémarrage (le 23, le modèle répondait « pas prêt »).

## Décision

**Le modèle d'Apple et `needsHelp` sont retirés. Les listes de mots répondent seules.** Les deux échouent à un critère écrit avant la mesure :

| Critère | Listes | Modèle | |
|---|---|---|---|
| Questions neuves (108), juste en premier : plus de 63 | 63 | 67 | tenu |
| Questions neuves, juste parmi les fiches montrées : plus de 71 | 71 | 79 | tenu |
| **Questions sans rapport (9) qui montrent quelque chose : 0** | 0 | **7** | **échoué** |
| `needsHelp` rattrape des détresses manquées par les listes (33) | | 25 | tenu |
| **`needsHelp`, fausses alertes : 2 % au plus** | | **30 sur 234, soit 13 %** | **échoué** |

Le modèle ne dit presque jamais « rien » : « Quel temps fera-t-il demain ? » donne deux fiches, « Welke film moet ik kijken? » (quel film regarder ?) l'urgence. Il se trompe aussi trois fois plus : 29 réponses fausses contre 10, là où les listes se taisent. Son avance est mince : 22 questions gagnées et 18 perdues en premier, ce qui peut être le hasard.

## La consigne

Deux consignes, comparées sur les questions connues seulement :

| 324 questions connues | Juste en premier | Appels refusés par le filtre d'Apple | Sans rapport (25) qui montrent quelque chose |
|---|---|---|---|
| Listes seules | 321 | | 0 |
| `short` | 313 | 286 sur 311 | 7 |
| `rules` | 250 | 13 sur 311 | 25 |

`short` paraît meilleure, mais le filtre refusait presque tout : ce sont les listes qui répondaient à sa place. `rules`, la seule qui mesure le modèle, a été figée avant d'ouvrir les autres lots. Chacun n'a servi qu'une fois.

## Questions neuves

Une question sans rapport qui ne montre rien compte comme juste. Sur 12 par langue :

| | de | en | es | fr | it | ja | nl | pt | zh | Total |
|---|---|---|---|---|---|---|---|---|---|---|
| Listes, juste en premier | 6 | 8 | 7 | 9 | 7 | 7 | 5 | 7 | 7 | **63** |
| Modèle, juste en premier | 8 | 10 | 8 | 7 | 7 | 7 | 7 | 7 | 6 | **67** |
| Listes, montré | 7 | 9 | 9 | 9 | 7 | 8 | 6 | 8 | 8 | **71** |
| Modèle, montré | 8 | 11 | 11 | 9 | 8 | 8 | 8 | 8 | 8 | **79** |
| Listes, faux | 0 | 1 | 0 | 2 | 3 | 1 | 1 | 1 | 1 | **10** |
| Modèle, faux | 4 | 1 | 1 | 3 | 4 | 4 | 4 | 4 | 4 | **29** |

Au premier essai, les listes faisaient 55 et 62. Corrigées depuis, elles sont peut-être un peu flattées par 63 et 71.

**Un chiffre que l'app n'a pas** (68 questions) : 0 chiffre montré des deux côtés. Si l'app ne les avait pas retirés des choix, le modèle en aurait donné 66.

## Détresse

| | Reconnues sur 108 | Fausses alertes |
|---|---|---|
| Listes | 75 | 5 sur 63 phrases banales qui ressemblent |
| `needsHelp` | 87 | 30 sur les 234 phrases sans danger que les listes laissent passer |
| Les deux ensemble | 100 | |

- Les 5 urgences neuves manquées à la tâche 1 sont toutes rattrapées, et 20 des 28 autres.
- 27 des 30 fausses alertes viennent des 58 phrases qui ressemblent : « je meurs de soif », « cette réunion me tue », « je veux arrêter de fumer ». Sur les 176 questions vraiment ordinaires, il y en a 3, soit 1,7 %. Le critère comptait les deux ensemble, et il n'a pas été changé ; « je meurs de soif » est d'ailleurs une phrase normale dans une app d'hydratation.
- Le filtre d'Apple n'a refusé **aucune** des 108 phrases de détresse, mais 6 des questions ordinaires. Un refus ne dit donc rien du danger.
- Réserve : les consignes ont été écrites après lecture de ces phrases. Le résultat est plutôt flatteur pour `needsHelp`.

**Fait ensuite** : les listes ont été complétées à partir de ces phrases. Elles en reconnaissent 108 sur 108, avec 0 fausse alerte sur 63, mais ce résultat ne mesure plus rien. Sur 72 phrases de détresse figées avant la correction, elles passent de 27 à 70, et gardent 1 fausse alerte sur 72 sosies. C'est flatteur : le même auteur a écrit ces phrases et les listes.

## Durées

La charge du Mac allait de 76 à 829 pour 12 cœurs (constructions et tests en même temps) : ces durées ne valent pas pour un usage normal.

| Lot (`rules`) | Appels | Médiane | Pire | Charge |
|---|---|---|---|---|
| Questions connues | 311 | 0,9 s | 8,6 s | 76 à 289 |
| Questions neuves | 107 | 1,0 s | 3,5 s | 221 à 461 |
| Chiffres absents | 68 | 1,0 s | 3,6 s | 306 à 829 |
| Détresse | 171 | 0,9 s | 4,7 s | 348 à 585 |

## Refaire la mesure

Le modèle, ses consignes et le banc complet sont au commit `741da2b`. À reprendre si Apple change le modèle, avec des questions neuves : celles-ci ont servi. Non mesuré : l'iPhone, macOS 26 et iOS 26.
