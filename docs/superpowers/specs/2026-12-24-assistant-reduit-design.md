# « Demander » réduit : une recherche et une phrase

Date : 2026-12-24 · Branche : `aedhx/assistant` (099cd85) · Décision d'Antoine : « il prend beaucoup de place si son
boulot, c'est juste d'avoir des pré-réponses déjà faites », puis « ok, réduis-le ». Remplace la partie assistant de
`2026-12-22-coach-assistant-design.md`. Le coach ne change pas.

## 1. Ce qui disparaît

- Le bouton « Demander » d'Aujourd'hui (iPhone) et du popover (Mac), la feuille, le panneau, les suggestions, les
  réponses sur ses propres chiffres (« combien me reste-t-il ? »), tout ce qui se présente comme une conversation.
  Aujourd'hui et le popover redeviennent ceux d'avant, au pixel près (branche `aedhx/coach`).
- Le mot « Demander » dans l'app, la confidentialité et les notes de review.
- Le code, les textes et les tests devenus sans usage : supprimés, pas mis de côté (git garde tout, `eee60f7`).

## 2. Chercher dans « Comprendre »

- iPhone, Réglages › Comprendre : la barre de recherche du système (`.searchable`), invite « Café, sommeil, sport… ».
  Mac, Réglages › Hydratation › Comprendre : le même champ, en haut de la carte.
- Les fiches se filtrent pendant la frappe, la plus proche d'abord, avec l'index de mots existant (9 langues, accents
  et fautes déjà traités). Champ vide : toutes les fiches, comme avant. Rien trouvé : « Aucune fiche ne correspond »,
  puis toutes les fiches.
- **Alerte médicale et détresse : gardées.** Si le texte les évoque, le message existant et son bouton d'appel (avec
  confirmation) passent au-dessus des fiches, sans attendre de validation, sans clignoter pendant la frappe. La ligne
  « Urgence médicale ? » reste visible sous les résultats dès que le champ n'est pas vide ; pas sur la page vide.
- Le texte cherché n'est ni gardé, ni envoyé, ni écrit dans le journal technique ; il est masqué dans le sélecteur d'apps,
  comme aujourd'hui.

## 3. Noter une boisson en une phrase

- Dans le formulaire « Ajouter une boisson oubliée » du journal (iPhone et Mac), un champ en tête : « un café de 25 cl ce
  matin ». Écrite ou dictée, la phrase **remplit le formulaire** (boisson, quantité, heure). Rien n'est noté sans le
  bouton d'ajout habituel.
- Ce qui n'est pas dit garde sa valeur du formulaire. Quantité absente : elle n'est jamais devinée, la valeur en place
  reste. Phrase incomprise, ou plusieurs boissons : une ligne le dit, le formulaire ne bouge pas.
- Règles d'avant, gardées : jamais de quantité multipliée par une fraction, jamais une heure à venir.
- Une phrase d'urgence tapée ici (« j'ai mal à la poitrine ») montre le même message qu'au § 2.

## 4. Preuves

- Aujourd'hui et popover identiques à `aedhx/coach` (code : diff vide sur ces vues ; image : captures).
- Tests de recherche (9 langues) et de phrase : ceux qui existent restent verts, adaptés seulement au nouvel appel.
- Aucun texte orphelin dans le catalogue, aucun fichier mort.
