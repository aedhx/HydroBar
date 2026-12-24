# HydroBar 360 : proposition du 22 décembre 2026

Statut : validé par Antoine le 22 décembre 2026 (quatre nouveautés, ordre, autonomie complète). Recherches et maquettes :
`docs/research/2026-12-22-vision-360/`.

## L'idée en une phrase

La compagne d'eau calme, sur Mac, iPhone puis montre : elle comprend votre journée,
propose un seul geste à la fois, ne culpabilise jamais, et tout reste chez vous.

## Ce que la recherche dit

- **Concurrents.** 1 706 avis récents (11 apps iPhone, US, FR, GB), dont 674 notés 4 étoiles ou
  moins, lus un par un. Dans ces 674 : prix et abonnement environ 38 %, rappels environ 13 %,
  publicité 8 %, montre 6 %. Comptes par mots-clés, donc approchés. Reddit n'a pas pu être lu.
- **Nos points forts sont déjà les demandes n° 1** : toutes les boissons, tailles libres et
  correction du passé, gratuites et sans publicité. À dire sur la fiche App Store.
- **Le plus gros manque : la montre.**
- **Waterllama** a ajouté en septembre 2026 des bilans par IA et des questions à Siri. L'IA seule
  ne nous distinguera donc pas ; gratuite, locale, sourcée et aussi sur Mac, si.
- **Santé.** Les bénéfices prouvés de boire plus sont étroits (récidive de calculs, infections
  urinaires récidivantes chez certaines femmes). Ne jamais promettre peau, minceur, détox ou
  concentration. Le repère européen (2 L et 2,5 L) comprend les aliments.
- **Habitude.** Les plans « quand X, je bois » ont un effet moyen solide en général (d ≈ 0,65),
  non mesuré pour l'eau. Une habitude demande environ 2 mois, pas 21 jours.
- **Viralité.** Aucune preuve qu'une app d'hydratation ait grandi par le social. Les cartes à
  partager amènent peu de monde ; ce qui en amène, c'est ce qui ne marche qu'à deux.

## Le modèle local d'Apple : testé sur le Mac d'Antoine (macOS 27, AFM 3 Core Advanced)

Trois montages, avec des phrases réelles en français.

| Montage | Résultat |
|---|---|
| Le modèle va chercher lui-même les données (outils) | Échec : 0 appel d'outil sur 14 questions |
| Le modèle classe la question, l'app choisit la fiche | Moyen : classement souvent faux, refus absurdes du filtre |
| **L'app fournit tous les faits et chiffres, le modèle formule** | **Retenu** : 16 questions, aucun chiffre inventé, 0,3 à 3 s |

Décision du 23 décembre 2026 : le modèle n'écrit plus, il choisit une fiche ou un chiffre parmi ceux de l'app (génération
guidée). Voir `docs/superpowers/specs/2026-12-22-coach-assistant-design.md`, B2.

Décision du 24 décembre 2026, après mesure : **pas de modèle du tout dans « Demander »**. Il ne sait pas dire « rien » (7
questions sans rapport sur 9 reçoivent une fiche). Des listes de mots choisissent, sur tous les appareils. Voir
`docs/research/2026-12-22-vision-360/assistant-banc.md`.

Décision du même jour : **« Demander » est réduit** à une recherche dans « Comprendre » et à une
phrase qui remplit le formulaire d'une boisson oubliée. Voir `docs/superpowers/specs/2026-12-24-assistant-reduit-design.md`.

Défauts vus même dans le montage retenu, à traiter par du code :

- Médical : « insuffisance cardiaque » donne « je ne sais pas » au lieu de renvoyer au médecin, et
  « urine rouge » donne une phrase confuse. → Mots d'alerte repérés par du code **avant** le
  modèle, réponse fixe et relue.
- Saisie : « 75 cl » lu 75 ml, heure inventée, « ma mère a bu un café » compté. → Les nombres et
  unités sont lus par du code, le modèle ne sert qu'aux phrases que le code ne comprend pas, et
  rien n'est ajouté sans confirmation.
- Photo : boisson reconnue sur 2 photos sur 2, volume non vérifié. Pas de demande des
  utilisateurs. → Écarté.

Non testé : l'iPhone (modèle peut-être plus petit), les 7 autres langues, iOS 26.
Il faut iOS 26, un iPhone 15 Pro ou plus récent, et Apple Intelligence activé. **Tous les autres
ont le coach et les fiches vérifiées**, sans conversation libre.

## Ce qu'on construit

### 1. Coach (sans IA, tous les appareils)
- Une carte au plus sur Aujourd'hui, calculée sur les 4 dernières semaines : creux de la journée,
  jour faible, café tardif, avance confortable.
- **Déclic** : une phrase « quand je…, je bois un verre », choisie parmi des modèles, suivie en douceur.
- **Objectif expliqué** : d'où vient le chiffre, avec source ; objectif ou **maximum** fixé par un médecin.
- **Café et sommeil** : caféine du jour et heure limite conseillée selon le coucher.
- Garde-fous : pas plus de 300 ml proposés d'un coup, alerte calme au-delà de 1 L en une heure,
  jamais de rattrapage le soir.

### 2. Assistant « Demander » (remplacé le 24 décembre 2026 : recherche et phrase, voir plus haut)
- iPhone : une feuille, au clavier ou à la dictée. Mac : un champ dans le popover, jamais une fenêtre.
- Ajouter en une phrase, avec confirmation. Questions sur ses propres chiffres. Questions
  générales, réponses tirées d'une vingtaine de fiches sourcées, source affichée.
- Contrôle automatique : tout chiffre de la réponse doit exister dans les faits fournis, sinon
  l'app affiche la fiche telle quelle.
- Aucun nuage : pas de Private Cloud Compute, pas d'IA tierce.

### 3. Le paysage en feutrine (gamification)
- Chaque journée régulière coud une pièce dans une scène du mois. Rien ne se perd, rien ne s'achète.
- La scène du mois terminée devient la carte à partager, à la suite des cartes déjà prévues.

### 4. À deux (viralité)
- Une série commune avec une personne, par invitation. Bouton « Trinquer » qui envoie un « Santé ! ».
- Partage CloudKit, sans serveur. L'autre voit « bonne journée » ou rien : ni quantités, ni
  boissons, ni jours manqués, ni pause.
- Limites connues : chacun a besoin d'iCloud ; l'arrivée du « Santé ! » n'est pas garantie
  instantanée ; l'invitation d'une personne sans l'app reste à tester sur deux vrais iPhone.
- Autocollants iMessage de la goutte, dans le même lot.

### 5. Déjà approuvés
Cartes en feutrine et écran Essentiel ; rappels qui s'espacent et réglage par appareil ; Apple Watch.

### Petits ajouts utiles
Rapport PDF à donner à son médecin ; défis de 7 jours publiés en événements App Store.

## Ce qu'on ne fait pas
Classements, points, relances culpabilisantes, IA dans le nuage, photo du verre, SharePlay,
App Clip, programme d'entreprise, électrolytes, promesses de santé.

## Ordre proposé

1. **Version 1, le plus tôt possible** : ce qui est déjà construit + cartes et Essentiel + rappels.
   La fiche actuelle a 0 avis ; il faut de vrais utilisateurs et des notes avant de demander une
   mise en avant à Apple.
2. **Version 2, pour la Journée mondiale de l'eau (22 mars 2027)** : coach, assistant, paysage, à
   deux. Apple conseille de proposer sa candidature jusqu'à 3 mois avant, 2 à 3 semaines minimum.
3. **Version 3** : Apple Watch, puis événements d'été.

## Risques
- **Règle Apple 5.1.3(ii)** : pas de « personal health information » dans iCloud. Aucune donnée
  lue dans Santé n'y part, mais les verres notés y sont. Zone grise, à prévoir dans la note de
  validation ; pour « À deux », ne partager que « bonne journée ».
- **Règle 1.4.1 et conditions du modèle d'Apple** : aucune réponse médicale dangereuse ou fausse.
- **Les fiches** : une partie des sources n'a été lue qu'en résumé ; chaque fiche est à relire sur
  sa source avant publication.
