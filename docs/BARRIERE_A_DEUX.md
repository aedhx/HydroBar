# Essayer « À deux » avant de le construire

« À deux » repose sur un partage iCloud entre deux personnes. Avant de dessiner le moindre écran, il faut
vérifier qu'il marche pour de vrai, entre deux comptes Apple. Vous avez votre iPhone. Claude pilote
l'autre personne, dans un simulateur : un iPhone dessiné à l'écran de votre Mac.

Vous aurez un banc d'essai : une page de boutons, sans décor, absente de l'app publiée. Il ne touche pas à
vos prises et ne publie aucune de vos vraies journées, seulement une journée inventée.

## Quand

**Après la sortie de la V1, pas avant.** Le droit demandé ci-dessous rend inutilisables les fichiers de signature
actuels de vos apps, ceux qui servent à publier la V1.

## Avant tout : votre accord

Pour créer l'invitation, l'app a besoin d'un droit de plus chez Apple, « iCloud Extended Share Access »,
sur l'identifiant commun aux apps iPhone et Mac. Sans lui, l'app s'arrête net. L'activer ne touche à aucune
donnée et ne donne pas accès au nom de l'autre personne. Il faudra ensuite refaire les fichiers de signature
de vos apps, celui de la version Mac à télécharger compris.

Répondez à Claude : **« d'accord pour activer le droit À deux »**. Rien n'est construit avant.

## Deux règles

- **Ne touchez jamais un lien d'invitation sur votre Mac.** Il pourrait y ouvrir la version d'essai, sur vos
  vraies données. Les liens se touchent sur l'iPhone.
- Le mot de passe du second compte, c'est vous qui le tapez. Claude ne le voit pas et ne le demande pas.

## Se préparer

Il vous faut un second compte Apple, avec iCloud. Claude essaie d'abord tout seul sa façon de piloter le simulateur,
et ne vous appelle que si elle marche. Il ouvre alors le simulateur et s'arrête. Vous y connectez
le second compte, dans Réglages. Dites « connecté » quand l'écran du mot de passe est fermé.

## Vos gestes, sur l'iPhone

Après la flèche, ce que vous devez voir. Si c'est autre chose, ne réparez rien : dites à Claude le numéro et
ce que vous voyez.

1. Dans HydroBar, Réglages › Données, touchez « Sauvegarder (JSON)… ». → Un fichier est enregistré. Coupez
   ensuite « Synchroniser avec iCloud » dans les réglages : sinon les verres notés pendant l'essai n'arriveraient
   jamais sur votre Mac. → L'interrupteur est éteint. Dites « fait ».

*Claude note la version de votre app, puis installe le banc et l'ouvre. L'app habituelle est cachée pendant les
essais, vos prises sont toujours là. Il crée l'invitation de l'autre personne et vous montre un code QR.*

2. Touchez « Voir le compte », puis fermez HydroBar : faites-la glisser vers le haut dans le sélecteur d'apps. →
   « compte … » et quatre signes. Dites-les à Claude : ils doivent différer des siens.
3. Scannez le code avec l'appareil photo et touchez le lien. → iOS montre une invitation. **Notez le nom
   affiché**, puis ouvrez l'app : « Lien touché reçu, app fermée (à froid) ». Dites-le à Claude, même si ça
   ne marche pas.
4. Touchez « Accepter l'invitation reçue ». → « Statut reçu », puis « acceptée ». Dites le chiffre du statut.
5. Touchez « Santé ! ». → « envoyé ». Rien ne sonne encore. Dites « fait ».

*Claude dit « Santé ! » de l'autre côté, une première fois, sans que rien ne sonne. Puis il abonne l'autre
personne.*

6. Touchez « Poser l'abonnement » et acceptez les notifications. → « posé, notifications autorisées ».
7. Touchez « Santé ! » et dites « fait ». → « envoyé ». Claude vous dit si l'autre personne a sonné. Sinon, on
   s'arrête là : on ne pourrait rien conclure de ses silences.
8. **L'essai le plus important.** Revenez à l'écran d'accueil et dites « fait ». → **« Santé ! » s'affiche en
   moins de deux minutes.** Notez le délai. Puis Claude publie une journée : pendant deux minutes, rien ne
   doit sonner.
9. Fermez HydroBar dans le sélecteur d'apps et dites « fait ». → « Santé ! » s'affiche encore.
10. Rouvrez HydroBar et touchez « Partir ». → « fait ». Dites « fait ».

*Claude vérifie que l'autre personne lit « vous n'êtes plus à deux » et que rien n'a sonné chez elle.*

11. Sans fermer HydroBar, scannez le même code et touchez le lien. → « Lien touché reçu, app ouverte (à
    chaud) », ou un refus d'iOS. Si le lien est reçu, touchez « Accepter l'invitation reçue ». → « acceptée » ou
    « ÉCHEC ». Dites ce que vous voyez : tout est possible.

*Claude efface l'invitation de l'autre personne. À vous d'inviter.*

12. Touchez « Créer l'invitation », puis « Copier le lien ». → « prête », puis « Lien copié ». Sur le Mac, cliquez
    dans la conversation avec Claude et faites ⌘V, sans toucher le lien. → Le lien s'y écrit : ce que vous copiez
    sur l'iPhone se colle sur le Mac, s'ils sont côte à côte. Sinon, dites-le. Claude rejoint, et vous dit quand
    c'est fait.
13. Touchez « Poser l'abonnement ». → « posé ».
14. Touchez « Santé ! » et dites « fait ». → « envoyé ». Claude vous dit si l'autre personne a sonné. Sinon, on
    s'arrête là.
15. Revenez à l'écran d'accueil et dites « fait ». → « Santé ! » s'affiche.
16. Rouvrez HydroBar et touchez « Retirer la personne ». → « fait, zone supprimée ». Dites « fait ».

*Claude vérifie, pendant deux minutes, que rien ne sonne chez la personne retirée.*

17. Touchez « Créer l'invitation » et dites « fait ». N'envoyez pas ce lien. → « prête ». Claude essaie de
    revenir avec l'ancien : il doit être refusé.
18. Touchez « Copier le journal », puis faites ⌘V dans la conversation, sur le Mac. → Un texte sans adresse, sans
    lien et sans compte entier.
19. Touchez « Partir ». → « fait ».
20. Touchez « Fermer le banc », puis fermez HydroBar dans le sélecteur d'apps et rouvrez-la. → L'app
    habituelle, avec vos prises.

*Claude remet votre version de départ et vous le dit. **À ce moment-là seulement**, rallumez « Synchroniser avec
iCloud » : tout est renvoyé, rien ne se perd. Si la version d'essai doit rester un temps, la synchronisation reste
éteinte.*

*Claude remet la version que vous aviez au départ. Si elle venait de TestFlight ou de l'App Store, il vous dira quoi
toucher. **Ne supprimez pas l'app** : vos prises partiraient de l'iPhone avec elle.*

## Ce que cet essai ne prouve pas

- L'arrivée d'une notification sur un vrai iPhone quand c'est l'autre personne qui la reçoit.
- Ce qui se passe si l'app n'est pas encore installée quand on touche le lien : il faut un second vrai iPhone.
- Le refus d'une troisième personne. Si vous avez un troisième compte Apple, dites-le : Claude ouvre un autre
  simulateur, et vous l'y connectez.
- La vraie base d'iCloud. Ces essais se font dans la base d'essai ; il faudra refaire les mêmes gestes dans la
  vraie avant la sortie. Cela ne se défait pas : Claude vous demandera d'abord votre accord par écrit.

## Et après

Si l'étape 8 échoue, « À deux » reste possible, mais « Santé ! » arrivera sans garantie. Si l'étape 4, 12 ou 17
échoue, il faut revoir le partage avant d'aller plus loin.
