# Accueil « Et aussi » et astuces au bon moment — design

Date : 2026-12-21 · Base : arbre fusionné (voir § 6) · Validé par Antoine le
2026-12-21 (« ok go » sur la recommandation)

## 1. But

L'accueil règle l'app (pourquoi, objectif, touches, rappels) mais ne montre
rien de ce qu'elle sait faire d'autre : défis, widget et Centre de contrôle,
Siri, l'app sur l'autre appareil et la synchro iCloud. On le montre sans
allonger le réglage :

1. **Une seule page finale, « Et aussi »** (iPhone et Mac) : trois cartes à
   lire, rien à régler.
2. **Des astuces au bon moment** (iPhone, TipKit) : une fonction présentée
   quand elle sert, pas d'avance.

**Hors champ, volontairement :**
- **« Soutenir » n'apparaît pas dans l'accueil.** La règle du pack Soutien
  reste : une seule mention discrète après le 7ᵉ jour régulier, jamais de
  fenêtre imposée. La page dit seulement « Gratuit, sans abonnement. »
- Pas de visite guidée en plusieurs écrans, ni de réaffichage de l'accueil
  pour les utilisateurs déjà installés.
- Pas d'astuces sur Mac : le popover reste calme, et la page « Et aussi »
  y suffit.

## 2. Page « Et aussi » (dernière étape de l'accueil)

### 2.1 Place et navigation

- Elle s'ajoute **après les rappels**. Avec l'étape « Pourquoi » de
  `aedhx/ios-onboarding-why`, l'accueil compte 5 étapes : pourquoi,
  objectif, touches, rappels, et aussi. `stepCount` passe de 4 à 5 ; le
  bouton de l'étape des rappels devient « Suivant » et « Terminé » passe sur
  la nouvelle page.
- L'anneau de progression et « Étape %lld sur %lld » suivent `stepCount`
  sans autre changement. `-HBOnboardingStep 5` ouvre directement la page.
- Aucun réglage n'est écrit par cette page : la quitter par « Terminé » ou
  revenir en arrière ne change rien.

### 2.2 Contenu

Titre « Et aussi », sous-titre « Trois choses à savoir, rien à régler. »
Trois cartes, chacune avec un symbole SF, un titre court et une ou deux
phrases :

| Carte | iPhone | Mac |
|---|---|---|
| **Défis** | « Des défis de quelques jours, à votre rythme. Par exemple : Pas de soda. » Bouton « Voir les défis » (§ 2.3). | Même texte, sans bouton : « Dans le popover, page Défis. » |
| **Partout** | « Ajoutez un verre depuis le widget, le Centre de contrôle ou Siri : « Ajoute de l'eau dans HydroBar ». » | « Ajoutez un verre depuis les raccourcis clavier, les Raccourcis ou Siri. » |
| **L'autre appareil** | « HydroBar existe aussi sur Mac, dans la barre des menus. Tout se synchronise par iCloud, sans compte. » `ShareLink` « Envoyer le lien » vers la fiche App Store. | « HydroBar existe aussi sur iPhone. Tout se synchronise par iCloud, sans compte. » Code QR vers la fiche App Store. |

Le nom du défi cité est celui du catalogue (`ChallengeText`, défi `noSoda`),
pas une chaîne recopiée. La phrase Siri reprend une phrase réellement
déclarée dans `AppShortcutsProvider` (`HydroBarIntents.swift`), traduite par
Apple dans chaque langue ; sinon la carte n'en cite pas. Le texte de la
carte Mac « Partout » ne cite que ce que l'app Mac propose vraiment (à
vérifier au plan : raccourcis clavier, Raccourcis, Siri, widget du bureau).

Sous les cartes, une ligne discrète : « Gratuit, sans abonnement. »

**Lien App Store** : `https://apps.apple.com/app/id6822246305`, en un seul
endroit (constante de HydroBarCore, ex. `AppLinks.appStore`). C'est un
achat universel : la même fiche sert l'iPhone et le Mac.

**Code QR (Mac)** : généré localement par Core Image
(`CIFilter.qrCodeGenerator`), dans la cible Mac (pas dans HydroBarCore),
mis à l'échelle sans lissage (`interpolation(.none)`), environ 88 pt, avec
la légende « Scannez avec l'iPhone ». Décoratif pour VoiceOver : le lien est
aussi donné en bouton « Ouvrir dans l'App Store ».

**Synchro coupée ou sans compte** : si `SyncState` vaut `.noAccount`, la
carte ajoute « Connectez-vous à iCloud dans les Réglages pour
synchroniser. » Si la synchro est `.disabled` (interrupteur coupé, build
sans iCloud), la phrase sur la synchro est retirée. Les autres états
gardent le texte de base.

### 2.3 « Voir les défis » (iPhone)

Le bouton termine l'accueil comme « Terminé » (même envol de l'anneau, même
`onFinish`), puis ouvre la page des défis du pager (celle de
`ChallengeCard`, aujourd'hui dans `SantePage`). Il ne lance aucun défi :
le choix se fait sur la page, avec son texte et ses règles.

### 2.4 Mise en page

- iPhone : `stepLayout` existant, cartes sur `Brand.inset` (rayon 18), même
  typographie que les autres étapes. Les cartes défilent si le texte est
  grand (Dynamic Type) ; le pied de page reste en place.
- Mac : fenêtre 440 × 400 inchangée, zone d'étape défilante (déjà en place
  sur la branche « Pourquoi »). Le code QR se range à droite de la carte
  « L'autre appareil ».
- Les nouvelles chaînes passent dans `HydroBarShared/Localizable.xcstrings`,
  9 langues, vouvoiement, U+202F devant ; : ? ! % en français.

## 3. Astuces au bon moment (iPhone, TipKit)

### 3.1 Règles (Core, pures)

Une règle par astuce, testable sans TipKit, dans HydroBarCore (Foundation
seulement). Chacune reçoit un instantané (`TipFacts`) : jours d'usage
distincts du journal, objectif atteint au moins une fois, nombre de prises
ajoutées dans l'app, défi déjà commencé un jour, widget ou commande déjà
utilisés (prise venue d'un intent).

| Astuce | Montrée quand | Plus jamais montrée quand |
|---|---|---|
| **Widget** : « Votre progression sur l'écran d'accueil : touchez longuement le fond d'écran, puis Modifier. » | objectif atteint au moins un jour | une prise vient du widget, de la commande ou de Siri |
| **Défis** : « Envie d'un petit défi ? Pas de soda, un verre au réveil… » | 3 jours d'usage distincts, aucun défi jamais commencé | un défi est commencé |
| **Centre de contrôle et Siri** : « Sans ouvrir l'app : Centre de contrôle, ou « Dis Siri, ajoute de l'eau dans HydroBar ». » | 10 prises ajoutées dans l'app | une prise vient d'un intent ou de la commande |

### 3.2 Affichage

- `Tips.configure([.displayFrequency(.daily)])` au lancement iPhone : au
  plus une astuce par jour, toutes confondues.
- Chaque astuce s'affiche en `popoverTip` (ou `TipView` dans la page si le
  popover gêne) à l'endroit dont elle parle : Défis sur la carte ou le point
  de page des défis, Widget et Centre de contrôle sous l'anneau
  d'Aujourd'hui. L'emplacement exact se fixe au plan, en suivant les plaques
  déjà sous l'anneau.
- **Jamais en même temps qu'autre chose** : pas d'astuce tant que l'écran
  n'est pas calme au sens de la demande d'avis (`isHidden` faux, pas de
  fête, pas de plaque, pas de feuille), ni le jour où la demande d'avis ou
  la mention du pack Soutien s'affiche.
- Fermer l'astuce (×) l'invalide pour toujours. Faire l'action qu'elle
  décrit l'invalide aussi (« plus jamais montrée » du tableau).
- Debug : `-HBTips show` (toutes visibles, `showAllTipsForTesting`) et
  `-HBTips reset` (`resetDatastore`), documentés dans `docs/TESTFLIGHT_IOS.md`.

## 4. Tests

- Core : chaque règle d'astuce (seuils exacts, invalidation), le choix du
  texte de la carte « L'autre appareil » selon `SyncState`, la constante du
  lien App Store.
- Vue : `stepCount` = 5, « Suivant » à l'étape des rappels, « Terminé » à
  la dernière, `-HBOnboardingStep 5`.
- Gardes Core inchangées (`check-core-imports.sh`, `check-core-standalone.sh`) :
  TipKit et Core Image restent hors de HydroBarCore.

## 5. Recette (à ajouter dans TESTFLIGHT_IOS.md)

1. Accueil complet sur iPhone et sur Mac : les 5 étapes, la page « Et
   aussi » lisible en très grand texte, « Envoyer le lien » ouvre la feuille
   de partage, le QR Mac s'ouvre sur la fiche avec l'appareil photo de
   l'iPhone.
2. « Voir les défis » ferme l'accueil et ouvre la page des défis.
3. `-HBTips show` : les trois astuces aux bons endroits, en français et en
   anglais ; × les fait disparaître pour de bon.
4. Sans `-HBTips` : une seule astuce par jour au plus, jamais pendant la
   fête de l'objectif.

## 6. Branche et ordre

- Cette page cite les défis, la synchro et vit à côté du pack Soutien : elle
  se construit **sur l'arbre fusionné** (site-identity → gamification →
  onboarding-why → sync → dashboard → santé → perso → sensations, avec
  soutien), après la recette et la fusion qu'Antoine décidera.
- Si la fusion tarde, repli possible : construire sur `aedhx/ios-sensations`
  avec `stepCount` 3 → 4, et noter le passage à 5 dans les notes de fusion
  avec la branche « Pourquoi ».

## 7. Correctifs de fusion (validés le 2026-12-21)

Trois écarts laissés par la fusion des deux lignées, corrigés avant la page
« Et aussi » :

a. **Plaques « Pourquoi » et Soutien au format commun.** `UsageReasonPrompt`
   et `SupportNudgeCard` passent à `PlateView` (icône, titre, phrase, ✕,
   balayage à gauche pour écarter, styles de cartes suivis), comme le bonus
   d'objectif et la suggestion de touche. La plaque « Pourquoi » garde ses
   cinq choix pleine largeur, qui tiennent lieu de bouton d'action ; ✕ et le
   balayage valent « Plus tard ». La plaque Soutien a un titre, une phrase,
   « Découvrir » et ✕. Logique d'affichage et ordre inchangés : bonus
   d'objectif, raison, suggestion de touche, Soutien.

b. **Série synchronisée en entier.** `streakPauses` et `celebratedMilestones`
   rejoignent `SyncedSettings` (fiches `.setting` génériques, sans schéma
   CloudKit), comme `showStreak` et `usageReason`. Les jalons fêtés se
   fusionnent par **union** : un médaillon fêté sur un appareil ne se refête
   pas sur l'autre. Les pauses gardent la règle du registre, **le plus récent
   gagne** : « Reprendre » efface ou raccourcit une pause et chaque appareil
   archive les congés terminés sous son propre identifiant, ce qu'une union
   ressusciterait ou dédoublerait. `milestonesSeeded` reste local.

c. **Haptiques qui ne se chevauchent plus.** La double tape du jour de défi
   réussi ne tombe plus sur le médaillon de jalon : si un médaillon attend ou
   est à l'écran, elle attend sa fermeture puis joue un court instant après.
   La file est une logique pure de HydroBarCore, testée.
