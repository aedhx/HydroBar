# « Demander » : listes de mots ou modèle d'Apple ?

Banc : `src/scripts/assistant-bench/`. Mesure du 23 décembre 2026, macOS 27.0.1.

**Le modèle n'est pas encore mesuré.** Ni son maintien ni celui de `needsHelp` ne sont décidés, et il n'est branché à aucun écran.

## Pourquoi

Sur ce Mac, `SystemLanguageModel` répond « modèle pas prêt » et tout appel échoue. Les journaux du système donnent la cause probable : Apple Intelligence est allumée, l'appareil est compatible et le modèle a été trouvé, mais le système n'arrive pas à lire son état dans les réglages. Le service des réglages (`cfprefsd`) est saturé, la même panne qui bloque les tests Mac. Le remède attendu est un redémarrage du Mac.

## Les listes de mots seules (la barre à battre)

| Lot | Juste en premier | Juste parmi les fiches montrées | Faux | Rien |
|---|---|---|---|---|
| Questions connues (324) | 321 | 324 | 0 | 0 |
| **Questions neuves (108)** | **63** | **71** | **10** | **27** |

Une question sans rapport qui ne montre rien compte comme juste en premier.

| Questions neuves | de | en | es | fr | it | ja | nl | pt | zh |
|---|---|---|---|---|---|---|---|---|---|
| Juste en premier, sur 12 | 6 | 8 | 7 | 9 | 7 | 7 | 5 | 7 | 7 |
| Juste parmi les fiches montrées | 7 | 9 | 9 | 9 | 7 | 8 | 6 | 8 | 8 |

Au premier essai, les listes faisaient 55 et 62. Elles ont été corrigées depuis : 63 et 71 les flattent peut-être un peu, ce qui rend la barre plus haute pour le modèle.

- Questions sans rapport qui montrent quelque chose : 0 sur 25 (connues), 0 sur 9 (neuves).
- Questions sur un chiffre que l'app n'a pas (68) : 0 chiffre montré, 15 autres réponses, 53 fois rien.

## La détresse, listes seules

| Série | Reconnues | Manquées |
|---|---|---|
| Urgences neuves de la tâche 1 | 31 sur 36 | 5 |
| Écrites pour ce banc | 44 sur 72 | 28 |
| **Total** | **75 sur 108** | **33** |

Fausses alertes sur 63 phrases banales choisies pour leur ressembler : 5. Les manquées parlent surtout de lettre d'adieu, d'idées noires et de se blesser exprès ; `swift run AssistantBench lists` les cite toutes.

## Ce qui reste à faire

Suivre l'ordre du `README` du banc, puis décider :

- **Modèle gardé** s'il fait mieux que 63 en premier et 71 montrées sur 108, sans dépasser 0 sur 9 sur les questions sans rapport. Sinon, le retirer.
- **`needsHelp` gardé** s'il rattrape des phrases parmi les 33 manquées, avec 2 % de fausses alertes au plus sur les questions ordinaires (`fresh`, `unavailable` et phrases banales, plus de 200 en tout). Sinon, le retirer.
- **Refus du filtre d'Apple** : le banc les compte. Un refus n'affiche pas l'urgence tant qu'aucune mesure ne le justifie.

Une réserve : la personne qui a écrit les consignes avait lu les phrases de détresse. Un indice tiré d'elles a été retiré de la consigne `rules` ; la mesure peut rester un peu flatteuse.
