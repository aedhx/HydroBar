# « À deux » — conception

Approuvé dans la Vision 360 (V2). Étude technique : `docs/research/2026-12-22-vision-360/duo-cloudkit.md`.

## 1. But

Deux personnes comptent leurs bonnes journées communes, et peuvent se dire « Santé ! ». C'est la seule raison, dans l'app, d'en parler à quelqu'un : elle ne marche qu'à deux.

## 2. Ce que l'autre voit

« Bonne journée », ou rien. Jamais une quantité, une boisson, un objectif, une pause, une raison d'usage, ni un jour « manqué ». Une bonne journée est celle que la série calme compte déjà (la moitié de l'objectif). Elle se calcule sur les prises notées dans HydroBar, jamais sur une prise lue dans Santé. Le seuil est la moitié de l'objectif du jour ; si la personne a accepté à la main un supplément après le sport, il en fait partie, comme pour sa série. La politique de confidentialité et les notes de relecture le disent.

**Révisé le 2026-12-24.** Le chiffre commun est « 14 bonnes journées à deux ce mois-ci » : les jours du mois où les deux ont eu une bonne journée, depuis le lien. Il ne redescend pas quand un jour manque, et repart avec le mois, comme le paysage.

Pourquoi pas une série qui casse : à deux, « En pause » dit forcément que c'est l'autre, et une série rompue désigne un fautif. Une pause ne se partage donc pas, et rien ne se perd pendant qu'elle dure. Une journée corrigée après coup (prise ajoutée ou retirée) corrige le chiffre.

Un voyage ne réécrit pas le passé : quand un appareil change de fuseau, il ne publie ni ne retire plus rien pour les jours d'avant. Le jour du lien est figé au moment du lien.

Retirer quelqu'un (« Ce n'est pas la bonne personne ») supprime toute la zone ; une nouvelle invitation en crée une autre.

Avant de créer ou d'accepter une invitation, un écran dit exactement ce qui est partagé, avec le prénom choisi, et demande l'accord. Il dit aussi qu'iCloud garde l'heure d'écriture des fiches.

## 3. Écrans

- **iPhone, page Santé et feuille Série** : une plaque « À deux ». Sans lien : une phrase et « Inviter quelqu'un », « Coller une invitation ». Avec lien : les deux prénoms, les bonnes journées à deux du mois, les sept derniers jours en deux rangées de gouttes, « Trinquer ».
- **Mac** : la même plaque dans le popover, jamais une fenêtre.
- **Trinquer** : une fois par jour et par personne. Le bouton devient « Santé ! envoyé ». Un envoi raté le dit et reste disponible.
- **Fin** : « Ne plus être à deux », une confirmation, effet immédiat. L'autre lit « Vous n'êtes plus à deux », sans raison.
- **Invitation** : feuille de partage ou copie du lien, une seule place, « X vous a rejoint » avec « Ce n'est pas la bonne personne ».

## 4. Technique

Une zone `Duo` et un partage de zone chez la personne qui invite, une seule place à usage unique, aucune permission publique. Opérations CloudKit simples, aucun second moteur de synchro. Une fiche « Santé ! » par auteur, réécrite, jamais supprimée ; chacun s'abonne à celle de l'autre par une notification visible. Prénom chiffré, 30 caractères au plus. La notification dit « Santé ! » sans prénom : son texte serait enregistré en clair. L'invitation à usage unique demande le droit `com.apple.developer.icloud-extended-share-access`, avec la seule valeur `InProcessOneTimeLinks`. Jours de plus de 35 jours supprimés par leur auteur.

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
