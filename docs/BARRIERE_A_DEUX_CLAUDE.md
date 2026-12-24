# Barrière « À deux » : la partie de Claude

Complète `BARRIERE_A_DEUX.md`, que suit Antoine. Points a à h : § 7 de
`research/2026-12-22-vision-360/duo-cloudkit.md`. « A » est l'iPhone d'Antoine, « B » le second compte. Les
commandes citées n'ont pas été essayées ici.

## Règles

- **Après la sortie de la V1**, décidé : activer le droit invalide les profils de signature existants, ceux de la V1
  compris. Ensuite, refaire tous les profils avant la première correction de la V1.
- Rien avant « d'accord pour activer le droit À deux » : ni capacité, ni construction signée. L'identifiant est le
  même pour les deux apps (`com.adxcool.HydroBar`). Une seule valeur : `InProcessOneTimeLinks`. Tous les profils
  sont à refaire, Developer ID compris ; un DMG signé avec l'ancien profil ne s'ouvrirait pas.
- Antoine tape le mot de passe. Aucune capture du simulateur entre l'ouverture de Réglages et « connecté ».
- Jamais l'app Debug Mac dans la session d'Antoine : mêmes réglages et même journal que la sienne.
- Pas de schéma déployé en production sans accord écrit.
- `simctl` : agir sur l'identifiant du simulateur de l'essai, jamais sur `booted`.

## Avant de faire venir Antoine

1. Choisir et **essayer** le moyen de piloter le simulateur, banc ouvert, sans compte : toucher chaque bouton, faire
   défiler, lire le journal, coller (iOS demande la permission), répondre à la demande de notifications, revenir à
   l'accueil, lire une notification affichée. Tant que cela ne marche pas de bout en bout, ne pas l'appeler.
2. Un pilote existe, celui des essais de la montre : un test d'interface qui obéit à un fichier de commandes
   (`touche|…`, `textes`, `accueil`, `lance|…`). Il est dans l'espace de travail `watch`, sous
   `build/essais-montre/pilote`, hors du dépôt. Le copier, ne pas le modifier sur place. À changer dans la copie : les
   identifiants des simulateurs, écrits dans `p.sh`, et la version minimale d'iOS (27.0) pour l'essai iOS 18.
   « Santé ! » contient une espace fine : chercher `~Santé`.
3. L'arrêter pendant qu'Antoine tape le mot de passe.
4. Relever la version **et le build** de HydroBar sur l'iPhone :
   `xcrun devicectl device info apps --device <iPhone> --bundle-id com.adxcool.HydroBar`. Demander son origine à
   Antoine : TestFlight, App Store ou développement. Garder de quoi réinstaller la même.

## Préparer

1. Version Debug **signée** (sans `CODE_SIGNING_ALLOWED=NO`, sinon `AppSync.gate` ferme iCloud et le banc le dit).
   Vérifier le droit : `codesign -d --entitlements - <app>`.
2. iPhone : après la sauvegarde JSON d'Antoine, installer par-dessus l'app, puis lancer une fois avec
   `-HBDuoBench`. Le banc reste ouvert ensuite, sans argument, jusqu'à « Fermer le banc ».
3. B : un simulateur de la version d'iOS la plus récente, même lancement. « Voir le compte » des deux côtés :
   quatre signes différents.
4. Passer le lien de B à A par un code QR. Le lien de A arrive dans la conversation : `simctl pbcopy`, puis
   « Coller un lien ».
5. Journal de B : « Copier le journal », puis `simctl pbpaste`.

## Pendant les gestes d'Antoine

| Après son geste | Sur B | Attendu | Point |
|---|---|---|---|
| 1 | « Créer l'invitation », « Copier le lien », code QR | « prête » | a |
| 3 | Rien. Noter le nom affiché, à froid ou non, et la ligne « Prêt à recevoir un lien touché » | Si elle manque, iOS a gardé l'ancienne scène | f |
| 4 | Noter « Statut reçu » chez A ; « Relire l'état » | 1 (à prendre) ou 0 (inconnu) ; place prise, « à deux, 0 bonne journée commune » | a |
| 5 | « Santé ! », puis « Poser l'abonnement » | Les deux types existent **avant** tout abonnement | b |
| 7 | B à l'écran d'accueil **avant** le geste | **B sonne.** Sinon ses silences ne comptent pas : chercher pourquoi, ou passer au montage 2 | b |
| 8 | « Santé ! ». Deux minutes après l'arrivée : « Publier un jour factice » | A sonne une fois, puis plus rien | b, c |
| 9 | « Santé ! » | A sonne, app fermée de force | d |
| 10 | B à l'écran d'accueil avant le geste ; deux minutes ; « Relire l'état » | Rien ne sonne ; « vous n'êtes plus à deux » | g |
| 11 | « Relire l'état » avant et après, puis « Partir » et « Relire l'état » | **I5** : noter si l'ancien lien rouvre la zone après un départ volontaire. S'il la rouvre : « à deux », nouvelle date de début. À la fin, « pas de zone » | g |
| 12 | Coller le lien, garder une copie (**lien n° 1**), « Accepter », noter « Statut reçu », « Relire l'état », « Poser l'abonnement » | « à deux » | a |
| 14 | B à l'écran d'accueil **avant** le geste | **B sonne.** `cheers-owner` existe donc, et B entendrait sa suppression | b |
| 15 | « Santé ! » | A sonne, côté qui invite | b |
| 16 | **I4** : B à l'écran d'accueil avant le geste, y reste deux minutes ; ensuite « Relire l'état » | **Rien ne sonne** (la zone supprimée emporte la fiche « Santé ! ») ; « vous n'êtes plus à deux » | g |
| 17 | Coller le lien n° 1, « Accepter » | **ÉCHEC**. Accepté : grave, la zone recréée garde l'ancienne adresse | g |
| 20 | Rien. Réinstaller sur l'iPhone la version relevée au départ, par-dessus | Même version, même build, prises intactes | |

Pour revenir à une version TestFlight ou App Store, c'est Antoine qui touche « Installer » ou « Mettre à jour ». Si
seul « Ouvrir » est proposé, ne pas faire supprimer l'app : ses prises partiraient. Laisser la version Debug, banc
fermé, jusqu'à la prochaine version publiée, et le lui dire.

**Synchro du journal coupée pendant tout l'essai** (geste 1), rallumée seulement une fois la version d'origine remise.
L'état de synchro ne distingue pas la base d'essai de la vraie : une prise envoyée à la première passe pour « connue
d'iCloud », et la version publiée ne la renverrait jamais. Couper efface l'état, rallumer renvoie tout. Ne pas installer
le banc avant la réponse d'Antoine. Si la version Debug reste, la synchro reste coupée.

Garder chaque code `CKError` : lien déjà pris, zone disparue, ancien lien. Ils règlent les messages de la tâche 3.

## Compléments, chacun à proposer à Antoine

- **Troisième compte (a).** Dans un **autre** simulateur, jamais à la place de B : se déconnecter y effacerait
  l'état. Antoine le connecte. Pendant le second tour, après le geste 12 : lien n° 1, « Accepter ». → ÉCHEC.
- **iOS 18 (a).** Simulateur iOS 18 avec le compte B : créer une invitation que A accepte, puis l'inverse. Le lien y
  passe par `__oneTimeURL(forParticipantID:)`, jamais exécuté.
- **Même invitation acceptée deux fois.** Sur B, à deux : recoller le lien, « Accepter ». → « acceptée », même date
  de début.
- **Lien touché avec sa propre invitation en attente (I1).** B crée une invitation, puis touche le lien de A sans le
  coller. → « acceptée », ou `linkNeeded` avec l'invitation de B intacte. `linkNeeded` à chaque fois : iCloud ne laisse
  pas relire l'adresse ordinaire avant d'entrer, et la tâche 3 doit demander de coller le lien.
- **Invitations croisées.** A et B créent chacun la leur ; A accepte celle de B, puis B colle celle de A. → ÉCHEC chez B,
  puis « à deux » des deux côtés.
- **Entrée au dernier instant.** Difficile à provoquer. Au moins vérifier que `closeSeat` passe (invitation en attente,
  puis acceptation d'une autre). Le conflit lui-même suppose que l'entrée d'une personne change l'étiquette du
  partage : non prouvé.
- **Statut inconnu.** Si « Statut reçu » vaut 0 pour une place libre, B crée une invitation, puis colle un lien de A. →
  `invitationUsed`, invitation de B intacte. La tâche 3 doit alors proposer « Partir » d'abord.
- **Départ à moitié fait.** Couper le réseau de l'invité pendant « Partir » ; si le journal dit ÉCHEC et que l'autre lit
  déjà « vous n'êtes plus à deux », recoller le même lien. → « acceptée », nouvelle date de début.
- **Deux zones.** Deux appareils sur le compte B : l'un accepte, l'autre crée une invitation au même moment. →
  `severalLinks` partout, puis « Partir » règle tout.
- **Second appareil de l'auteur (e).** Deux appareils sur B, abonnés tous les deux ; « Santé ! » depuis l'un. → A sonne,
  l'autre appareil de B non.

## Montage 2 : une autre session du Mac

Pour le Mac : lien touché, app quittée (d), et second appareil de B (e).

1. Copier l'app Debug signée dans `/Users/Shared/`, sans l'ouvrir.
2. Antoine ouvre l'autre session et y connecte B. Il y colle dans Terminal :
   `open /Users/Shared/HydroBar.app --args -HBDuoBench`. Si l'accueil s'ouvre, le fermer.
3. Refaire le tableau ci-dessus. En plus : quitter l'app Mac, « Santé ! » depuis A, noter si le Mac l'affiche.
4. Un lien touché peut ouvrir l'ancienne app de `/Applications` : le coller, et noter ce qui s'est passé.
5. Supprimer ensuite l'app de `/Users/Shared/`.

Ne prouve rien de propre à l'iPhone du côté de B. Le simulateur, lui, ne prouve ni les notifications ni les liens
reçus sur un vrai iPhone du côté de B. Aucun des deux ne prouve « app pas encore installée ».

## Production (h)

1. Accord écrit d'Antoine : le schéma déployé ne se retire pas, et `name` doit y être chiffré dès le départ.
2. Vérifier dans la console que les quatre types existent, avec `name` chiffré, `left`, `day`, `sentAt`.
3. Version Debug avec `com.apple.developer.icloud-container-environment` = `Production`, sans enregistrer ce
   changement dans le dépôt. Des développeurs disent que cela marche ; Apple ne le confirme pas. L'arrivée des
   notifications avec `aps-environment` de développement est inconnue : si rien n'arrive, conclure sur TestFlight.
4. Refaire les gestes 2 à 20.
