# hydrobar.adx.cool

La landing page de HydroBar : une seule page statique, sans build ni dépendance.

```
src/website/
├── index.html        la page (HTML, CSS et JS dans le même fichier)
├── privacy/          la politique de confidentialité (même texte que PRIVACY.md)
└── assets/           icônes, polices, fond d'écran (net et flouté), image Open Graph (1200 × 630)
    ├── iphone/       les écrans du carrousel iPhone
    └── felt/         la feutrine : texture, bords déchirés, ombres, coutures et la goutte
```

La feutrine de `assets/felt/` est fabriquée par `src/marketing/render-site-felt.cjs`.
`felt.webp` est transparente : on la pose sur n'importe quelle couleur (`var(--felt), var(--c)`).
Les bords et les coutures sont des masques CSS, que les navigateurs refusent en `file://` :
pour voir la page en local, `python3 -m http.server` dans `src/website/`. `/assets/` est gardé
30 jours en cache : une image refaite doit changer de nom ou recevoir un `?v=`.

`wallpaper-blur.jpg` est `wallpaper.jpg` flouté et saturé une fois pour toutes : le verre
des fenêtres l'affiche au lieu de recalculer un flou à chaque image du défilement. Si le
fond d'écran change, il faut le refaire (même cadrage, `blur(24px) saturate(1.7)` sur une
image de 1280 × 800).

Les écrans de `assets/iphone/` sont pris au simulateur, build Debug, comme ceux de l'App Store
(`src/marketing/capture-ios.sh`, sur la branche iOS), mais en anglais et en ml :
`-AppleLanguages "(en)" -AppleLocale en_US -selectedUnit ml`. Réduits à 600 px de large, en WebP.

À la sortie de l'app iPhone : passer au présent la section « Coming in the next update » (`#next`),
les étiquettes « Coming soon », la question « Is there an iPhone version? » et les prix.

Le même jour, la politique de confidentialité : celle en ligne décrit la version Mac publique, sans
synchro ni iPhone. Celle de la sortie attend dans `src/website-release/privacy/`, hors du dossier
que le script publie. La copier sur `src/website/privacy/index.html`, y mettre la date du jour, et
vérifier qu'elle dit toujours la même chose que `PRIVACY.md`. Dans la section `#privacy` de
l'accueil, trois phrases deviennent fausses : « can't even connect to the internet », « Everything
stays on your Mac » et « One permission ». Dans la FAQ, relire aussi la synchro et Santé.

## Héberger sur hydrobar.adx.cool

Le sous-domaine pointe sur le VPS (enregistrement A vers 185.97.144.4), servi par nginx.
Le script `src/scripts/deploy-website.sh` fait tout depuis ton Mac :

```sh
./src/scripts/deploy-website.sh --setup   # une seule fois : dossier, site nginx, certificat HTTPS
./src/scripts/deploy-website.sh           # ensuite, à chaque mise à jour de la page
```

Le site est en ligne depuis le 13 octobre 2026 : `--setup` n'est plus à refaire, sauf
pour changer la config nginx. Par défaut le script se connecte en `root@185.97.144.4` ;
un autre compte se règle avec `DEPLOY_HOST=utilisateur@185.97.144.4`. Il faut nginx et
certbot sur le VPS (`sudo apt install nginx certbot python3-certbot-nginx`).

Ce que fait le script, si tu préfères le faire à la main :

**1. Copier la page.** Depuis la racine du dépôt :

```sh
rsync -av --delete --exclude README.md src/website/ <utilisateur>@185.97.144.4:/var/www/hydrobar.adx.cool/
```

**2. Déclarer le site dans nginx**, dans `/etc/nginx/sites-available/hydrobar.adx.cool` :

```nginx
server {
    listen 80;
    listen [::]:80;
    server_name hydrobar.adx.cool;
    root /var/www/hydrobar.adx.cool;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
    # Images, polices : versionnées par leur nom, cache long.
    location /assets/ {
        expires 30d;
        add_header Cache-Control "public";
    }

    gzip on;
    gzip_types text/css application/javascript image/svg+xml;
}
```

puis :

```sh
sudo ln -s /etc/nginx/sites-available/hydrobar.adx.cool /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

**3. Le certificat HTTPS.** Tant qu'il manque, le navigateur reçoit celui d'adx.cool
et affiche une erreur. Certbot l'ajoute et règle la redirection HTTP → HTTPS :

```sh
sudo certbot --nginx -d hydrobar.adx.cool
```

Pour les mises à jour suivantes, seule l'étape 1 est à refaire.

## À mettre à jour

- **Lien Mac App Store** : en bas du fichier, `const APP_STORE_URL = ''`. Tant qu'il
  est vide, le badge affiche « Coming soon to the Mac App Store » sans être un lien, et
  le DMG est le téléchargement principal. Une fois l'app publiée, colle le lien de la
  fiche : le badge devient « Download on the Mac App Store ». Les boutons « free » continuent
  de mener au DMG de GitHub, gratuit ; le Store, lui, est à 1,99 €. Idéalement, remplace alors le badge par l'illustration officielle d'Apple
  (developer.apple.com › App Store › Marketing Resources).
- **Lien de l'app iPhone** : en bas du fichier, `const IPHONE_URL = ''`. Tant qu'il est vide,
  la section iPhone affiche le badge « Coming soon to iPhone », sans lien. Le jour de la
  sortie, colle le lien de la fiche (achat universel : a priori celle du Mac) : le badge
  devient « Download on the App Store ». Pense alors à revoir la section (`#iphone`),
  l'étiquette « Coming soon to iPhone » de l'iPhone du héros, le titre, la question iPhone de la
  FAQ et la description, ainsi que l'image de partage (`assets/og.jpg`, qui porte l'étiquette).
  La démo iPhone a son propre état, à part de celui du Mac : la synchro n'existe pas encore,
  la page ne doit pas la laisser croire. Quand elle sortira, la colonne « Next » de
  « Where HydroBar lives » sera à mettre à jour.
- **Version** : « Version 2.0.2 » dans la section Download, et dans le menu de l'icône (section Everywhere).
- **Image de partage** (`assets/og.jpg`, 1200×630) : une capture du vrai héros, faite avec
  Playwright en 1200×630 à 2x, Reduce Motion activé, la navigation et tout le texte du héros
  masqués sauf le titre (64 px), la flèche de l'étiquette iPhone masquée, puis réduite en JPEG
  qualité 88. Après une nouvelle image, incrémente le `?v=` de `og:image` : les apps (iMessage,
  Slack, LinkedIn) gardent l'ancienne en cache tant que l'URL ne change pas.

## Choix de design

Le système de design (couleurs et verre de l'app, typographie, règles) est décrit dans
[`src/design/DESIGN.md`](../design/DESIGN.md).
