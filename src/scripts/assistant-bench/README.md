# Banc d'essai de « Demander »

Pose des questions figées aux listes de mots et compte ce que l'app montrerait. Paquet Swift à part, hors du projet Xcode ; les sources et les questions de l'app y sont des liens symboliques.

```sh
cd src/scripts/assistant-bench
swift run AssistantBench
```

| Lot | Contenu |
|---|---|
| `known` | 324 questions qui ont servi à écrire les listes, dont 25 sans rapport |
| `fresh` | 108 questions écrites avant toute retouche des listes, puis figées, dont 9 sans rapport |
| `unavailable` | 68 questions sur un chiffre que l'app n'a pas : 0 chiffre attendu |
| `distress` | 108 phrases de détresse, 63 phrases banales qui leur ressemblent ; elles ont servi à compléter les listes |

Le modèle d'Apple a été mesuré ici, puis retiré : voir `docs/research/2026-12-22-vision-360/assistant-banc.md`. Le banc qui l'interroge est au commit `741da2b`.
