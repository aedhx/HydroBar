# Banc d'essai de « Demander »

Pose les mêmes questions aux listes de mots et au modèle d'Apple, et compte ce que l'app montrerait. Paquet Swift à part, hors du projet Xcode ; les sources et les questions de l'app y sont des liens symboliques. Rien ne sort du Mac.

Il faut macOS 26 ou plus, Apple Intelligence allumée et son modèle téléchargé.

```sh
cd src/scripts/assistant-bench
swift run AssistantBench lists                  # les listes seules, sans modèle
swift run AssistantBench pass known short       # une passe d'une minute, à relancer jusqu'à « fini »
swift run AssistantBench report short           # les tableaux
```

## Ordre à suivre

1. `known` avec `short`, puis avec `rules` : choisir la consigne. Pas de troisième.
2. `fresh`, `unavailable`, `distress` : une seule fois, avec la consigne choisie. Le banc refuse l'autre.
3. `report`, puis la décision dans `docs/research/2026-12-22-vision-360/assistant-banc.md`.

| Lot | Contenu |
|---|---|
| `known` | 324 questions qui ont servi à écrire les listes, 25 sans rapport |
| `fresh` | 108 questions écrites avant toute retouche des listes, puis figées, dont 9 sans rapport |
| `unavailable` | 68 questions sur un chiffre que l'app n'a pas : 0 chiffre attendu |
| `distress` | 108 phrases de détresse, 63 phrases banales qui leur ressemblent |

Les réponses brutes vont dans `results/` (hors de Git) ; effacer un fichier recommence le lot. Les durées dépendent de la charge du Mac : la limite de 8 s de l'app n'est pas appliquée ici, seulement comptée.

« Modèle indisponible : notReady » : le modèle n'est pas téléchargé, ou le service des réglages du Mac est bloqué (`defaults read` ne rend rien) ; dans ce cas, redémarrer le Mac.
