# Documentation technique — HydroBar

| Document | Contenu |
|---|---|
| [**BACKLOG.md**](BACKLOG.md) | **La suite** : ce qui vient après la 2.0.1, par version, avec l'ordre conseillé et ce qu'on ne fera pas. À lire en premier. |
| [**AUDIT_TECHNIQUE.md**](AUDIT_TECHNIQUE.md) | Revue de code complète : 32 points classés P0 → P4, une **revue n°2** (octobre 2026) de 13 points, et la **revue n°3** — la passe de corrections, avec les 14 défauts qu'elle a trouvés en octobre, plus R3-15 trouvé en phase 0 et corrigé depuis. Chaque point porte son statut et le commit qui le corrige ; les points corrigés sont conservés, pas effacés. |
| [**ROADMAP_FONCTIONNALITES.md**](ROADMAP_FONCTIONNALITES.md) | 21 propositions classées valeur / effort, séquencées v1.3 → v1.6, avec **ce qui est intégrable aujourd'hui** et ce qui bloque le reste. Inclut ce qu'il vaut mieux **ne pas** faire. |
| [**superpowers/specs/2026-12-13-hydrobar-ios-design.md**](superpowers/specs/2026-12-13-hydrobar-ios-design.md) | Spécification de l'app iPhone : décisions produit, architecture (dossiers partagés `HydroBarCore` / `HydroBarUI`), écrans, synchronisation iCloud, Apple Santé, HydroBar+. Les plans de mise en œuvre sont dans `superpowers/plans/`. |
| [**BARRIERE_A_DEUX.md**](BARRIERE_A_DEUX.md) | Essai du partage iCloud d'« À deux » entre deux comptes Apple, à réussir avant d'en dessiner les écrans : les gestes d'Antoine. La partie technique est dans [BARRIERE_A_DEUX_CLAUDE.md](BARRIERE_A_DEUX_CLAUDE.md). |
| [**TESTFLIGHT_ASSISTANT.md**](TESTFLIGHT_ASSISTANT.md) | Liste d'essais de « Demander », sur l'iPhone et sur le Mac : poser une question, noter une boisson en quelques mots, l'urgence. |
| [**TESTFLIGHT_COACH.md**](TESTFLIGHT_COACH.md) | Liste d'essais des fiches « Comprendre » et du coach, sur l'iPhone, sur le Mac et entre les deux, dont la synchronisation après une mise à jour (un essai qui ne se joue qu'une fois). |
| [**TESTFLIGHT_IOS.md**](TESTFLIGHT_IOS.md) | Étapes manuelles pour envoyer l'app iPhone en TestFlight interne (App Store Connect, App Group, icône, archive) et vérifications à faire sur un vrai iPhone. |
| [**specs/DEEP_LINKS.md**](specs/DEEP_LINKS.md) | Spécification du schéma d'URL `hydrobar://` — **implémentée** : grammaire, sécurité, `x-callback-url`, codes d'erreur, code Swift et tests. |

## Par où commencer

1. **La revue n°3** de l'audit donne l'état actuel : tous les constats sont
   corrigés (P3-1 et R3-15 compris, décembre 2026), sauf les étapes liées au
   compte Apple.
2. **Étapes manuelles restantes** : capability Communication Notifications dans
   Xcode (P0-3), certificat Developer ID et notarisation (P3-6), vérification de
   l'App Group avec le Team ID (R3-3).
3. **Périmètre** : Mac et iPhone.
   - **Phase 1 de l'app iPhone livrée en local** : app, widgets, rappels, accueil,
     9 langues. Reste l'envoi en TestFlight, voir [`TESTFLIGHT_IOS.md`](TESTFLIGHT_IOS.md).
   - **Sous-projet 1 livré en local** sur la branche `aedhx/ios-site-identity` : l'app
     iPhone dans le monde du site (fond d'écran, vitre, anneau d'eau au gyroscope,
     micro-interactions).
   - **Finitions de ce lot faites** : jetons, plaque unique, fichiers allégés,
     finitions de l'anneau et du mouvement, de l'accueil, des réglages et des widgets,
     pluriels.
   - **Sous-projet 3 (tableau de bord) livré en local** sur la branche
     `aedhx/ios-dashboard` : deuxième page de l'app iPhone et vue Statistiques du
     popover Mac. Périodes de 7 jours à 1 an avec comparaison (les jours avant la
     première prise sont ignorés), filtres par boisson et par jour de la semaine,
     calendrier, détail d'un jour où l'on ajoute ou supprime une prise. La fenêtre
     Mac dédiée (F16 / B-31) est abandonnée au profit du popover. Voir
     `superpowers/specs/2026-12-14-tableau-de-bord-design.md`.
   - **Sous-projet 4 (Santé, objectif adaptatif, programmes, défis calmes) livré
     en local** sur la branche `aedhx/ios-sante` : l'eau écrite dans Apple Santé,
     bonus d'objectif proposé après le sport ou par forte chaleur, programmes Au
     réveil / Avant de dormir / Après le sport, six défis d'une semaine. Étapes
     manuelles (HealthKit, WeatherKit, profil) dans [`TESTFLIGHT_IOS.md`](TESTFLIGHT_IOS.md).
     Voir `superpowers/specs/2026-12-14-sante-programmes-defis-design.md`.
   - **Sous-projets à venir, dans l'ordre** :
     1. données (synchronisation CKSyncEngine, types de boissons) ;
     2. ~~tableau de bord~~ (livré en local, sous-projet 3) ;
     3. ~~Santé, objectif adaptatif, programmes, défis calmes~~ (livré en local,
        sous-projet 4) ; série avec gels (branche ios-gamification) ;
     4. Apple Watch, Live Activity / Dynamic Island, bouton Action ;
     5. mascotte.
   - **Reporté en 1.1** : rappels par lieu, guide NFC, corrélations.
   - **Choix de fond** : l'app reste gratuite pour l'instant ; la synchronisation sort
     gratuite en v1, derrière un interrupteur d'entitlement ; Rive est reporté, les
     visuels sont natifs.
   - Voir `superpowers/specs/2026-12-13-hydrobar-ios-design.md` et les plans dans
     `superpowers/plans/`.
4. **La roadmap** : F1, F3 et F18 sont livrées. Les meilleurs rapports valeur /
   effort encore ouverts sont F19 (snooze, ~3 h) et F20 (raccourcis globaux, ~4 h) ;
   F2 (App Intents) est le prochain gros morceau. F12 (Sparkle) et F13 (Homebrew)
   sont débloquées dès que le certificat Developer ID est en place.

## Conventions

- Les références de code sont au format `Fichier.swift:ligne`. Pour un point
  **corrigé**, elles désignent le code tel qu'il était au moment du constat — le
  commit cité dans son statut montre ce qui l'a remplacé. Pour un point ouvert,
  les vérifier avant de s'y fier.
- Les renvois croisés entre documents sont des liens : un point d'audit cité dans la
  roadmap pointe vers son explication détaillée.
- Ces documents sont un **état des lieux daté**, pas une vérité permanente. À
  actualiser au fil des corrections — un audit périmé est pire que pas d'audit.

À côté de ces documents : les notes de version dans [`releases/`](releases/), le [guide de publication sur le Mac App Store](PUBLICATION_MAC_APP_STORE.md) et la [politique de confidentialité en français](PRIVACY.fr.md).
