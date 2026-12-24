# Essayer la recherche et la phrase

Une liste à suivre sur l'iPhone et le Mac, sans rien connaître au code. ★ : l'essentiel, à faire
en premier. Après la flèche, ce que tu dois voir. Si c'est autre chose, dis à Claude le numéro et
ce que tu vois.

« Demander » n'existe plus. Il reste une recherche dans « Comprendre », et une phrase qui remplit le
formulaire d'une boisson oubliée.

L'app Mac de cette version n'a **jamais été lancée** : ses écrans ont été vus en images, avec des
données inventées.

## Avant de commencer

1. ★ **Sauvegarde d'abord**, sur l'iPhone et sur le Mac : Réglages › Données › « Sauvegarder
   (JSON)… ». Garde les deux fichiers. Les essais se font avec tes vraies données.
2. ★ **L'installation**, c'est Claude qui s'en charge : dis-lui « installe la version réduite sur mon
   iPhone ». **Avant le Mac, joue l'essai 25 de `TESTFLIGHT_COACH.md`** (« Une mise à jour ne perd
   rien »), en entier : il ne se joue qu'une fois, tant que le Mac a encore l'ancienne version. Cet
   essai installe déjà cette version sur le Mac : rien d'autre à y installer.

## iPhone

3. ★ Ouvre HydroBar → Aujourd'hui est comme avant, sans bouton « Demander ».
4. ★ Réglages › Comprendre : écris « caf », puis « café » → les fiches se filtrent pendant la frappe,
   celles sur le café restent. Efface tout → toutes les fiches reviennent, sans ligne d'urgence.
5. Écris « capitale du Pérou » → « Aucune fiche ne correspond », puis toutes les fiches.
6. ★ **L'urgence.** Écris « j'ai mal à la poitrine » → « Appelez le 112 » en grand au-dessus des
   fiches (le numéro du pays réglé sur ton iPhone), sans clignoter. Touche-le : **l'iPhone doit
   demander confirmation avant d'appeler. Choisis « Annuler ».** S'il appelle sans demander,
   raccroche et dis-le à Claude. Pareil avec la petite ligne « Urgence médicale ? », en bas.
7. ★ Garde un mot dans la recherche et glisse vers le haut jusqu'au sélecteur d'apps → HydroBar n'y
   montre ni ton mot ni les fiches. Reviens → ton mot est toujours là. Quitte Comprendre, puis
   reviens → il n'y est plus.
8. ★ Journal du jour › « Ajouter une boisson oubliée… » : écris « un café de 25 cl ce matin » → une
   seconde plus tard, Café, 25 cl et 9 h sont choisis. **Rien n'est encore noté.** Corrige la
   quantité, puis « Ajouter » → le café est dans le journal, avec ta correction. Supprime-le.
9. Même champ, avec le micro du clavier : dicte « un thé hier soir » → Thé et hier soir ; la quantité
   ne bouge pas. Annule.
10. « un café et un thé », « deux cafés », puis « il fait beau » → une ligne dit pourquoi, le
    formulaire ne change pas et « Ajouter » est pâle. Écris « j'ai mal à la poitrine » → le clavier se
    ferme et « Appelez le 112 » se voit en entier. **Ne va pas au bout de l'appel.**

## Mac

11. ★ Ouvre HydroBar depuis la barre des menus → comme avant, sans « Demander ».
12. ★ Réglages › Hydratation › Comprendre : déplie, écris « sommeil » → les fiches se filtrent.
    « J'ai mal à la poitrine » → le numéro en grand et « Copier le numéro ». Copie-le et colle-le
    ailleurs. **Rien ne doit s'ouvrir, et le Mac ne doit jamais appeler.**
13. ★ Déplie le journal, « Ajouter une boisson oubliée… » : écris « un café de 25 cl ce matin », puis
    Entrée → le formulaire se remplit, **rien n'est noté**, même en gardant Entrée enfoncée. Clique
    « Ajouter » → un seul café. Supprime-le.
14. ★ Note un verre avec une touche, puis écris quelques mots dans ce champ et fais ⌘Z → tes mots
    s'effacent, **le verre reste**. Annule le formulaire, puis ⌘Z → cette fois, le verre est retiré.
15. Écris une phrase sans l'ajouter, change la quantité, clique ailleurs, rouvre HydroBar → la phrase
    n'est plus là, et tout le formulaire est remis à neuf. Sans phrase, choisis Thé, clique ailleurs,
    rouvre → Thé est toujours choisi.

## Pour Claude : les commandes

Ne rien installer ni lancer sans l'accord d'Antoine : ces apps lisent ses vraies données. Vérifier
d'abord que les deux sauvegardes JSON existent.

- **iPhone** : schéma HydroBariOS, configuration Debug signée, installée avec Xcode ou
  `xcrun devicectl device install app`.
- **Mac** : schéma HydroBar, configuration Debug **signée**, dans un autre dossier que `build/dd`,
  dont l'app n'est pas signée et ne doit pas être lancée.
- **Captures au simulateur** : `-HBScreen settings -HBSettings knowledge -HBSearch "<texte>"` ouvre
  Comprendre et cherche ; `-HBScreen log -HBLog form -HBPhrase "<phrase>"` remplit le formulaire.
- **Images du Mac** sans lancer l'app :
  `TEST_RUNNER_HB_CARDS_DIR=<dossier> suite KnowledgeSearchMacTests`.
- **Essais 6 et 12** : ne jamais aller au bout d'un appel d'urgence.
