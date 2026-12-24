# Essayer « À deux » avant de le construire

« À deux » repose sur un partage iCloud entre deux personnes. Avant de dessiner le moindre écran, il
faut vérifier que ce partage marche pour de vrai, entre deux comptes Apple. Vous le faites ici avec un
banc d'essai : une page de boutons, sans décor, qui n'existe pas dans l'app publiée.

Une action par ligne. Après la flèche, ce que vous devez voir. Si c'est autre chose, ne réparez rien :
notez le numéro, touchez « Copier le journal » et envoyez-moi les deux.

Le banc ne publie aucune de vos vraies journées et ne touche pas à vos prises. Il écrit une journée
inventée, à la date du jour. Son journal ne montre ni adresse, ni lien, ni compte entier.

## Ce qu'il vous faut

- Votre iPhone, avec votre compte Apple. Plus bas, c'est « l'iPhone ».
- Un **second compte Apple**, avec iCloud activé. L'appareil où il est connecté s'appelle « **B** ».
- Pour B, au choix :

| | Montage 1 : un simulateur | Montage 2 : une autre session du Mac |
|---|---|---|
| Ce que c'est | Un iPhone dessiné à l'écran du Mac, connecté au second compte | Un autre utilisateur du Mac, connecté au second compte |
| Ce qu'il ne prouve pas | L'arrivée d'une notification, ou d'un lien reçu dans un message, sur un vrai iPhone du côté B | Tout ce qui est propre à l'iPhone du côté B. Un lien touché peut y ouvrir une ancienne version de l'app : collez-le |

Si vous n'en faites qu'un, prenez le montage 1. Avec les deux, vous pouvez aussi vérifier que votre
second appareil ne sonne pas quand c'est vous qui trinquez.

Ce qu'**aucun des deux** ne prouve :

- ce qui se passe si l'app n'est pas encore installée quand on touche le lien : il faut un second vrai
  iPhone ;
- le refus d'une troisième personne : il faut un troisième compte Apple.

## Préparer l'iPhone

1. Dans HydroBar, ouvrez Réglages › Données, puis « Sauvegarder (JSON)… ». → Un fichier est
   enregistré.
2. Dites-moi « installe le banc À deux sur mon iPhone ». → L'app s'ouvre sur des boutons. L'app
   habituelle est cachée pendant les essais, vos prises sont toujours là.
3. Fermez HydroBar en la faisant glisser vers le haut dans le sélecteur d'apps. → Elle disparaît.
4. Rouvrez-la en touchant son icône. → Le banc revient. Son journal, en bas, dit « Prêt à recevoir
   un lien touché ». Si cette ligne manque, dites-le-moi avant de continuer.
5. Touchez « Voir le compte ». → « compte … » et quatre signes.

## Préparer B, montage 1

6. Dites-moi « ouvre le banc À deux dans un simulateur ». → Le même banc, dans un iPhone à l'écran
   du Mac.
7. Dans le simulateur, ouvrez Réglages et connectez le second compte. Le mot de passe, c'est vous
   qui le tapez. → Votre second compte est en haut des Réglages.
8. Rouvrez HydroBar et touchez « Voir le compte ». → Quatre signes **différents** de ceux de
   l'iPhone.

## Préparer B, montage 2

**N'ouvrez jamais cette version de l'app dans votre session habituelle** : elle y utiliserait vos vraies données.

9. Dites-moi « prépare le banc À deux pour l'autre session du Mac ». → Je vous donne une ligne à
   coller dans Terminal.
10. Ouvrez l'autre session et connectez-y le second compte, dans Réglages Système. → Le second
   compte est en haut des Réglages Système.
11. Dans cette session, collez la ligne dans Terminal. → Une goutte apparaît dans la barre de menu.
   Si une fenêtre d'accueil s'ouvre, fermez-la.
12. Cliquez sur la goutte, puis sur « Voir le compte ». → Quatre signes **différents** de ceux de
   l'iPhone.

## Premier tour : B invite, l'iPhone rejoint

13. Sur B : « Créer l'invitation ». → « prête ».
14. Sur B : « Copier le lien », puis envoyez-le-vous par message ou par note. → Le lien se lit sur
   l'iPhone.
15. Sur l'iPhone : fermez HydroBar par le sélecteur d'apps. → Elle disparaît.
16. Sur l'iPhone : touchez le lien. → iOS montre une invitation. **Notez le nom qu'elle affiche.**
17. Acceptez d'ouvrir l'app. → Le journal dit « Lien touché reçu, app fermée (à froid) ». Sinon,
   copiez le lien, touchez « Coller un lien », et dites-le-moi.
18. Sur l'iPhone : « Accepter l'invitation reçue ». → « acceptée ».
19. Sur l'iPhone : « Relire l'état ». → « à deux, 0 bonne journée commune ».
20. Sur B : « Relire l'état ». → « place prise », puis « à deux, 0 bonne journée commune ».
21. Sur l'iPhone : « Santé ! ». → « envoyé ». Rien ne sonne encore, c'est normal.
22. Sur B : « Santé ! ». → « envoyé ». Rien ne sonne encore.
23. Sur l'iPhone : « Poser l'abonnement », et acceptez les notifications. → « posé, notifications
   autorisées ».
24. Sur B : « Poser l'abonnement », et acceptez les notifications. → « posé, notifications
   autorisées ».
25. Sur l'iPhone : revenez à l'écran d'accueil. → Le banc n'est plus à l'écran.
26. Sur B : « Santé ! ». → L'iPhone affiche « Santé ! » en moins de deux minutes. **C'est l'essai le
   plus important.** Notez le délai.
27. Sur B : « Publier un jour factice », puis attendez deux minutes. → **Aucune** notification sur
   l'iPhone.
28. Sur l'iPhone : « Publier un jour factice ». → **Aucune** notification sur B.
29. Sur l'iPhone : « Relire l'état ». → « à deux, 1 bonne journée commune ».
30. Sur l'iPhone : fermez HydroBar par le sélecteur d'apps. → Elle disparaît.
31. Sur B : « Santé ! ». → La notification arrive quand même sur l'iPhone.

## Montage 2 seulement : l'app du Mac quittée

32. Sur B : clic droit sur la goutte, puis « Quitter ». → La goutte disparaît.
33. Sur l'iPhone : « Santé ! ». → Dites-moi si le Mac affiche la notification ou non : les deux
   réponses m'intéressent.
34. Sur B : recollez la ligne dans Terminal. → La goutte revient, avec le banc.

## Les deux montages à la fois : ne pas s'entendre soi-même

Le simulateur et l'autre session sont tous deux sur le second compte.

35. Sur le simulateur : « Poser l'abonnement ». → « posé ».
36. Sur l'autre session : « Poser l'abonnement ». → « posé ».
37. Sur l'autre session : « Santé ! ». → L'iPhone sonne. Le simulateur **ne sonne pas**.

## Fin du premier tour : l'invité part

38. Sur l'iPhone : « Partir ». → « fait ». B ne sonne pas.
39. Sur B : « Relire l'état ». → « vous n'êtes plus à deux ».
40. Sur B : « Partir ». → « fait ».
41. Sur B : « Relire l'état ». → « pas de zone ».

## Second tour : l'iPhone invite, B rejoint

42. Sur l'iPhone : « Créer l'invitation ». → « prête ».
43. Sur l'iPhone : « Copier le lien », puis envoyez-le à B et **gardez-le** : c'est le lien n° 1. →
   Le lien se lit sur B.
44. Sur B : laissez HydroBar ouverte, et touchez le lien. → « Lien touché reçu, app ouverte (à
   chaud) ». Sinon : « Coller un lien ».
45. Sur B : « Accepter l'invitation reçue ». → « acceptée ».
46. Sur l'iPhone : « Relire l'état ». → « à deux ».
47. Sur B : « Relire l'état ». → « à deux ».
48. Sur l'iPhone : « Poser l'abonnement ». → « posé ».
49. Sur B : « Poser l'abonnement ». → « posé ».
50. Sur B : « Santé ! ». → L'iPhone sonne.
51. Sur l'iPhone : « Santé ! ». → B sonne.
52. Avec un troisième compte, si vous en avez un : ouvrez ou collez le lien n° 1, puis acceptez. →
   Refusé. Envoyez-moi ce journal : j'ai besoin de voir comment iCloud le dit.
53. Sur l'iPhone : « Retirer la personne ». → « fait, zone supprimée ».
54. Sur B, sans avoir fermé l'app : « Relire l'état ». → « vous n'êtes plus à deux ».
55. Sur l'iPhone : « Créer l'invitation ». N'envoyez pas ce nouveau lien. → « prête ».
56. Sur B : collez le lien n° 1. → « Lien collé, à accepter ».
57. Sur B : « Accepter l'invitation reçue ». → **ÉCHEC**, et c'est ce qu'il faut : une personne
   retirée ne revient pas. Si vous lisez « acceptée », dites-le-moi, c'est grave.

## Chacun invite l'autre

58. Sur l'iPhone : « Partir ». → « fait ».
59. Sur l'iPhone : « Créer l'invitation », puis envoyez son lien à B. → Le lien se lit sur B.
60. Sur B : « Créer l'invitation », puis envoyez son lien à l'iPhone. → Le lien se lit sur l'iPhone.
61. Sur l'iPhone : collez le lien de B, puis « Accepter l'invitation reçue ». → « acceptée ».
62. Sur B : collez le lien de l'iPhone, puis « Accepter l'invitation reçue ». → **ÉCHEC** : cette
   invitation n'existe plus.
63. Sur B : « Relire l'état ». → « à deux ».

## Avec iOS 18

Le lien à usage unique passe par un autre chemin sur iOS 18. Je n'ai pas pu l'essayer autrement.

64. Sur l'iPhone : « Partir ». → « fait ».
65. Dites-moi « ouvre le banc À deux dans un simulateur iOS 18 », puis connectez-y le second compte.
   → Le banc, dans un simulateur iOS 18.
66. Sur ce simulateur : « Créer l'invitation », puis envoyez le lien à l'iPhone. → Le lien se lit
   sur l'iPhone.
67. Sur l'iPhone : collez-le, puis « Accepter l'invitation reçue ». → « acceptée ».
68. Sur le simulateur : « Relire l'état ». → « à deux ».

## Ranger

69. Sur l'iPhone, puis sur B : « Copier le journal », et envoyez-moi les textes. → Deux textes, sans
   adresse ni lien.
70. Sur l'iPhone, puis sur B : « Partir ». → « fait ».
71. Sur l'iPhone, puis sur B : « Fermer le banc ». → « Banc fermé au prochain lancement ».
72. Fermez HydroBar par le sélecteur d'apps, puis rouvrez-la. → L'app habituelle, avec vos prises.

## En dernier : la vraie base d'iCloud

Tout ce qui précède se passe dans la base d'essai d'iCloud. Il faut tout refaire dans la vraie, une fois le
reste réussi. Cela modifie le compte iCloud de l'app et **ne se défait pas** : je ne le ferai que si vous
me l'écrivez.

73. Dites-moi « prépare la barrière en production ». → Je vous dis exactement ce qui change, avant
   de toucher à quoi que ce soit.
74. Donnez votre accord, puis refaites les deux tours. → Les mêmes résultats.

## Quoi me répondre

Le numéro de chaque étape, puis « oui », « non » ou « pas fait ». Et surtout :

- étapes 16 et 17 : le nom affiché par l'invitation, et si le lien touché a ouvert l'app ;
- étape 26 : la notification est-elle arrivée, et en combien de temps ;
- étape 31 : est-elle arrivée, app fermée par le sélecteur ;
- étape 57 : l'ancien lien est-il bien refusé ;
- les journaux.

Si l'étape 26 échoue, « À deux » reste possible, mais « Santé ! » arrivera sans garantie. Si les étapes
18, 20 ou 57 échouent, il faut revoir le partage avant d'aller plus loin.
