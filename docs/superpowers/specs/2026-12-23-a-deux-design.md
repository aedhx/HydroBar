# « À deux » — conception

Approuvé dans la Vision 360 (V2). Étude technique : `docs/research/2026-12-22-vision-360/duo-cloudkit.md`.

## 1. But

Deux personnes gardent une série commune, et peuvent se dire « Santé ! ». C'est la seule raison, dans l'app, d'en parler à quelqu'un : elle ne marche qu'à deux.

## 2. Ce que l'autre voit

« Bonne journée », ou rien. Jamais une quantité, une boisson, un objectif, une pause, une raison d'usage, ni un jour « manqué ». Une bonne journée est celle que la série calme compte déjà (la moitié de l'objectif). Elle se calcule sur les prises notées dans HydroBar, jamais sur une donnée lue dans Santé.

La série commune compte les jours où les deux ont eu une bonne journée. Un jour à un seul n'est pas un échec : il n'ajoute rien et ne casse rien avant le deuxième jour de suite (même grâce que la série calme). Une pause de l'un suspend la série commune sans dire de qui elle vient : « En pause ».

Avant de créer ou d'accepter une invitation, un écran dit exactement ce qui est partagé, avec le prénom choisi, et demande l'accord. Il dit aussi qu'iCloud garde l'heure d'écriture des fiches.

## 3. Écrans

- **iPhone, page Santé et feuille Série** : une plaque « À deux ». Sans lien : une phrase et « Inviter quelqu'un », « Coller une invitation ». Avec lien : les deux prénoms, la série commune, les sept derniers jours en deux rangées de gouttes, « Trinquer ».
- **Mac** : la même plaque dans le popover, jamais une fenêtre.
- **Trinquer** : une fois par jour et par personne. Le bouton devient « Santé ! envoyé ». Un envoi raté le dit et reste disponible.
- **Fin** : « Ne plus être à deux », une confirmation, effet immédiat. L'autre lit « Vous n'êtes plus à deux », sans raison.
- **Invitation** : feuille de partage ou copie du lien, une seule place, « X vous a rejoint » avec « Ce n'est pas la bonne personne ».

## 4. Technique

Une zone `Duo` et un partage de zone chez la personne qui invite, une seule place à usage unique, aucune permission publique. Opérations CloudKit simples, aucun second moteur de synchro. Une fiche « Santé ! » par auteur, réécrite, jamais supprimée ; chacun s'abonne à celle de l'autre par une notification visible. Prénom chiffré, 30 caractères au plus. Jours de plus de 35 jours supprimés par leur auteur.

Logique pure et testée dans HydroBarCore (`DuoReducer` : fiches vers état ; rapprochement des jours ; départs). CloudKit derrière un protocole `DuoTransport`.

La fin n'est conclue que si iCloud répond et que la zone n'existe plus, jamais sur une erreur de réseau.

## 5. À faire dès la V1

Le moteur de synchro actuel relève **toutes** les zones privées et ne trie pas les fiches reçues. Un Mac resté en V1 recevrait donc les fiches `Duo` d'un iPhone passé en V2. Le journal n'en souffrirait pas, le cache oui. La V1 doit déjà se limiter à sa zone et ignorer les autres.

## 6. Barrière avant toute interface

Une petite maquette, sur deux comptes iCloud : invitation à usage unique acceptée, troisième compte refusé ; notification visible filtrée du côté invité ; app fermée de force ; départs ; puis tout en production. Si la notification filtrée ne marche pas : notification silencieuse suivie d'une notification locale, sans promesse d'arrivée.

Cette barrière demande Antoine : un second compte Apple, et idéalement un second iPhone.

## 7. Apple

Règle 5.1.3(ii), pas de données de santé personnelles dans iCloud : ne rien partager d'autre que le § 2, l'expliquer dans les notes de relecture avec une vidéo des deux comptes. Politique de confidentialité à compléter. Nouvelles fiches à déployer en production avant la sortie.

## 8. Écarté

Groupes, classement, messages libres, relances si l'autre n'a pas bu, photo, présence en direct.
