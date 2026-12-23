#!/usr/bin/env node
// Rend les visuels de HydroBar à partir de template.html (Mac) et template-ios.html (iPhone).
//
//   node src/marketing/render.cjs             → images App Store Mac, 9 langues (2880 × 1800)
//   node src/marketing/render.cjs --ios       → images App Store iPhone, 9 langues (1320 × 2868)
//   node src/marketing/render.cjs --draft     → les mêmes, dans build/verif/fiche/ (images de travail),
//                                               avec ou sans --ios
//   node src/marketing/render.cjs --readme    → images du README (anglais)
//   node src/marketing/render.cjs --only fr-FR → une seule langue (ou plusieurs : fr-FR,ja)
//
// Les images Mac vont dans src/fastlane/screenshots/<langue>/, celles de l'iPhone dans
// src/fastlane/screenshots_ios/<langue>/ : deux dossiers, pour envoyer chaque plateforme à part.
//
// Un texte qui déborde, une goutte sur l'interface, une image à la mauvaise taille ou une
// mer qui ne se raccorde pas : le rendu va au bout, le dit, et sort en erreur.
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const { chromium } = require('playwright');
const { LOCALES } = require('./strings.cjs');
const { SCREENS, README_SCREENS, IOS_SCREENS, SYMBOLS, build, buildMac, buildIos } = require('./data.cjs');

// Le dossier src/ (captures de la fiche) et la racine du dépôt (images du README).
const ROOT = path.join(__dirname, '..');
const REPO = path.join(ROOT, '..');
const TEMPLATE = 'file://' + path.join(__dirname, 'template.html');
const TEMPLATE_IOS = 'file://' + path.join(__dirname, 'template-ios.html');
const args = process.argv.slice(2);
const only = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;
const draft = args.includes('--draft');
const locales = Object.keys(LOCALES).filter((locale) => !only || only.includes(locale));
if (only && locales.length !== only.length) throw new Error(`Langue inconnue dans --only ${only.join(',')}`);

// Une fiche : ses images dans l'ordre, les captures de l'app qu'elle montre, où elle va.
const MAC = {
  name: 'mac', label: 'Mac', size: '2880 × 1800', folder: 'fastlane/screenshots', draft: 'mac/',
  files: SCREENS.map((screen, index) => `${index + 1}_${screen}.jpg`), data: buildMac,
  // L'iPhone de l'image 7 et la carte du mois de l'image 5 ; `streak` date les images.
  captures: { today: 'today', month: 'card' },
  options: { width: 1440, height: 900, template: TEMPLATE, felt: true }, sheet: [256, 940],
  // Les noms des anciennes listes, à retirer du dossier.
  old: ['2_notification.jpg', '3_days.jpg', '4_stats.jpg', '5_bottle.jpg', '5_challenges.jpg', '6_everywhere.jpg'],
};
const IPHONE = {
  name: 'iphone', label: 'iPhone', size: '1320 × 2868', folder: 'fastlane/screenshots_ios', draft: '',
  files: IOS_SCREENS.map(([name], index) => `iphone_${index + 1}_${name}.jpg`), data: buildIos,
  captures: Object.fromEntries([...IOS_SCREENS.map(([, capture]) => capture).filter(Boolean), 'card'].map((name) => [name, name])),
  options: { width: 660, height: 1434, template: TEMPLATE_IOS, felt: true }, sheet: [200, 480],
  old: ['iphone_2_drinks.jpg', 'iphone_3_adapt.jpg', 'iphone_4_challenges.jpg', 'iphone_5_dashboard.jpg', 'iphone_6_free.jpg'],
};
const SHEETS = path.join(REPO, 'build/verif/fiche');
// Les brins de la feutrine (felt.html, part=fibres), refaits à chaque rendu, hors git.
const SYMBOL_FOLDER = path.join(REPO, 'build/shots/symbols');
const FIBRES = { side: 480, file: path.join(REPO, 'build/shots/fibres.png'), src: '../../build/shots/fibres.png' };

const warn = (message) => { console.warn(`  ⚠ ${message}`); process.exitCode = 1; };

async function launch() {
  // Chromium préinstallé (CI, conteneurs), sinon celui de Playwright.
  const executablePath = ['/opt/pw-browsers/chromium'].find((p) => fs.existsSync(p));
  return chromium.launch(executablePath ? { executablePath } : {});
}

/** Les symboles SF de l'interface (symbols.swift), en adresses « data: » : un masque CSS ne
    se charge pas depuis file://. */
function renderSymbols() {
  execFileSync('swift', [path.join(__dirname, 'symbols.swift'), SYMBOL_FOLDER, ...SYMBOLS], { stdio: 'inherit' });
  const sizes = JSON.parse(fs.readFileSync(path.join(SYMBOL_FOLDER, 'symbols.json'), 'utf8'));
  return Object.fromEntries(Object.entries(sizes).map(([name, [width, height]]) => [name, { width, height,
    src: `data:image/png;base64,${fs.readFileSync(path.join(SYMBOL_FOLDER, `${name}.png`)).toString('base64')}` }]));
}
let symbols;

async function open(browser, data, file, { width = 1440, height = 900, scale = 2, template = TEMPLATE } = {}) {
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: scale, colorScheme: 'dark' });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.addInitScript((d) => { window.__DATA = d; }, { ...data, symbols });
  await page.goto(template, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  // La feutrine se peint après le chargement : le gabarit dit quand il a fini.
  if (!errors.length) {
    const state = await (await page.waitForFunction(() => document.body.dataset.ready)).jsonValue();
    if (state !== 'yes') errors.push(state);
  }
  if (errors.length) throw new Error(`${file} : ${errors.join(', ')}`);
  return page;
}

async function shoot(browser, data, file, options = {}) {
  const page = await open(browser, data, file, options);
  // Un texte qui déborde de son cadre se voit à peine en miniature : on le refuse.
  const overflow = await page.evaluate(() => {
    const tooWide = (el) => el.scrollWidth > el.clientWidth + 1;
    // .fit : la boîte du titre et du sous-titre, aussi contrôlée en hauteur.
    const tooTall = (el) => el.classList.contains('fit') && el.scrollHeight > el.clientHeight + 1;
    return [...document.querySelectorAll('.copy h1, .copy p, .tabs, .tab span, .wbody, .row, .preset, .hold, .cc-head, .kpi .v, .seg span, .menu .item, .wkeys span, .mark, .fit, .chk, .ask, .ctl, .amountline')]
      .filter((el) => tooWide(el) || tooTall(el)).map((el) => el.textContent);
  });
  const label = path.relative(path.dirname(path.dirname(file)), file);
  if (overflow.length) warn(`${label} : texte trop long → ${overflow.join(' | ')}`);
  if (options.felt) {
    const { clash, small, covered, card, astray } = await page.evaluate(() => {
      const drop = document.querySelector('.felt-drop');
      const layer = (el) => Number(getComputedStyle(el).zIndex) || 0;
      const above = drop ? [...document.querySelectorAll('.phone, .mac, .desk, .card, .wdg, .ctl, .ask span')]
        .filter((el) => layer(el.closest('.scene') || el) <= layer(drop)) : [];
      return {
        clash: Boolean(document.querySelector('.copy').dataset.clash),
        small: document.querySelector('.copy').dataset.small,
        // La carte de l'image 6 : entière, et jamais sur le titre ni sur ce que le gabarit
        // déclare à garder visible (KEEP).
        card: window.CARD ? [
          ...(window.CARD.outline.some(([x, y]) => x < 0 || y < 0 || x > innerWidth || y > innerHeight) ? ['bord de l\'image'] : []),
          // Sur le Mac, elle est posée sur le bureau : rien n'en dépasse.
          ...(window.CARD.within && window.CARD.outline.some(([x, y]) => x < window.CARD.within.left || x > window.CARD.within.right
            || y < window.CARD.within.top || y > window.CARD.within.bottom) ? ['bord du bureau'] : []),
          ...window.CARD.keep.filter(({ rect }) => FeltStore.overlaps(window.CARD.outline, rect)).map(({ what }) => what),
        ] : [],
        // Sur le Mac, l'iPhone et la goutte ne mordent pas sur le bureau ; l'interface ne sort du bureau que
        // par le bas (image des défis, réglages : la page continue).
        astray: [...document.querySelectorAll('.desk')].flatMap((desk) => {
          const edge = desk.getBoundingClientRect();
          const phone = document.querySelector('.phone')?.getBoundingClientRect();
          return [
            ...(phone && phone.right > edge.left ? ['iPhone sur le bureau'] : []),
            // La goutte est sous le bureau : elle ne le cache pas, mais il la couperait (cadre compris).
            ...(drop && FeltStore.overlaps(drop.outline, { left: edge.left - 20, right: edge.right, top: edge.top, bottom: edge.bottom }) ? ['goutte coupée par le bureau'] : []),
            ...[...desk.querySelectorAll('.popover, .window, .menu, .notif, .widget')].filter((el) => {
              const rect = el.getBoundingClientRect();
              return rect.left < edge.left + 4 || rect.right > edge.right - 4 || rect.top < edge.top;
            }).map((el) => `${el.className} hors du bureau`),
            // Les Rappels continuent sous le bureau ; la fenêtre des Boissons y tient entière.
            ...[...desk.querySelectorAll(`.menu, .notif, .widget${D.screen === 'free' ? ', .window' : ''}`)].filter((el) => el.getBoundingClientRect().bottom > edge.bottom - 4)
              .map((el) => `${el.className} coupé`),
          ];
        }),
        covered: above.filter((el) => FeltStore.overlaps(drop.outline, el.getBoundingClientRect())).map((el) => el.className || el.textContent),
      };
    });
    if (clash) warn(`${label} : le titre touche la goutte`);
    if (small) warn(`${label} : titre réduit à ${small} points, illisible en vignette`);
    if (covered.length) warn(`${label} : la goutte cache l'interface (${covered.join(', ')})`);
    if (astray.length) warn(`${label} : ${astray.join(', ')}`);
    if (card.length) warn(`${label} : la carte coupe ou cache (${card.join(', ')})`);
  }
  fs.mkdirSync(path.dirname(file), { recursive: true });
  // JPEG : accepté par App Store Connect, et dix fois plus léger qu'un PNG ici.
  const jpeg = file.endsWith('.jpg');
  await page.screenshot({ path: file, clip: options.clip, ...(jpeg ? { type: 'jpeg', quality: 95 } : {}) });
  await page.close();
}

/** Largeur et hauteur d'un JPEG, lues dans son en-tête. */
function jpegSize(file) {
  const data = fs.readFileSync(file);
  for (let at = 2; at < data.length; at += 2 + data.readUInt16BE(at + 2)) {
    const marker = data[at + 1];
    if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) return [data.readUInt16BE(at + 7), data.readUInt16BE(at + 5)];
  }
  throw new Error(`JPEG illisible : ${file}`);
}

/** La mer sort d'une image là où elle entre dans la suivante. La feutrine est peinte
    `FeltStore.BLEED` points plus loin que le bord droit : cette bande doit être le début de
    l'image suivante, de la première crête jusqu'en bas. Quelques brins lissés autrement au
    bord de la toile sont admis ; une vague décalée d'un pixel, non. */
async function checkSea(browser, count, dataFor, options) {
  const { width, height } = options;
  const strips = [];
  for (let rank = 1; rank <= count; rank += 1) {
    const page = await open(browser, dataFor(rank), `raccord ${rank}`, options);
    const { bleed, crest } = await page.evaluate(() => ({ bleed: FeltStore.BLEED, crest: window.SEA_CREST }));
    await page.addStyleTag({ content: `html, body { width: ${width + bleed}px !important; } body > :not(.felt-layer) { display: none !important; }` });
    await page.setViewportSize({ width: width + bleed, height });
    const cut = async (x) => (await page.screenshot({ clip: { x, y: 0, width: bleed, height } })).toString('base64');
    strips.push({ crest, left: await cut(0), right: await cut(width) });
    await page.close();
  }
  const page = await browser.newPage();
  let broken = 0;
  for (let rank = 1; rank < count; rank += 1) {
    // `crest` : la hauteur de la première crête au bord droit. Au-dessus, le ciel change.
    const from = Math.ceil(strips[rank - 1].crest) + 8;
    const off = await page.evaluate(async ({ right, left, top }) => {
      const read = async (source) => {
        const image = new Image(); image.src = `data:image/png;base64,${source}`; await image.decode();
        const canvas = new OffscreenCanvas(image.width, image.height), pen = canvas.getContext('2d');
        pen.drawImage(image, 0, 0);
        return { width: image.width, height: image.height, data: pen.getImageData(0, 0, image.width, image.height).data };
      };
      const [a, b] = [await read(right), await read(left)];
      let off = 0, all = 0;
      for (let i = top * a.width * 4; i < a.data.length; i += 4) {
        all += 1;
        if ([0, 1, 2].some((c) => Math.abs(a.data[i + c] - b.data[i + c]) > 6)) off += 1;
      }
      return off / all;
    }, { right: strips[rank - 1].right, left: strips[rank].left, top: from * 2 });
    if (off > 0.004) {
      broken += 1;
      warn(`la mer ne se raccorde pas entre les images ${rank} et ${rank + 1} (${(off * 100).toFixed(1)} % des pixels du bord)`);
    }
  }
  await page.close();
  if (!broken) console.log(`✓ mer continue sur ${count - 1} raccords`);
}

/** Planche contact : la taille d'une vignette de recherche, puis en grand. */
async function contactSheet(browser, files, out, [small, large]) {
  const images = files.map((file) => `data:image/jpeg;base64,${fs.readFileSync(file).toString('base64')}`);
  const row = (width) => `<div>${images.map((src) => `<img src="${src}" width="${width}">`).join('')}</div>`;
  const page = await browser.newPage({ viewport: { width: 1960, height: 100 } });
  await page.setContent(`<style>body{margin:20px;background:#fff}div{display:flex;flex-wrap:wrap;gap:16px;margin-bottom:28px}img{border-radius:12px}div+div{gap:0}div+div img{border-radius:0}</style>${row(small)}${row(large)}`);
  await page.evaluate(() => Promise.all([...document.images].map((image) => image.decode())));
  fs.mkdirSync(path.dirname(out), { recursive: true });
  await page.screenshot({ path: out, fullPage: true });
  await page.close();
}

async function renderFibres(browser) {
  const page = await browser.newPage({ viewport: { width: FIBRES.side, height: FIBRES.side }, deviceScaleFactor: 2 });
  await page.goto(`file://${path.join(__dirname, 'felt.html')}?part=fibres&side=${FIBRES.side}`, { waitUntil: 'load' });
  fs.mkdirSync(path.dirname(FIBRES.file), { recursive: true });
  await page.screenshot({ path: FIBRES.file, omitBackground: true });
  await page.close();
}

/** Les images d'une fiche, sa planche contact par langue, et le raccord de la mer. */
async function renderListing(browser, listing) {
  await renderFibres(browser);
  const fibres = { src: FIBRES.src, side: FIBRES.side };
  for (const locale of locales) {
    const shots = path.join(REPO, 'build/shots/ios', locale);
    const missing = Object.keys(listing.captures).filter((name) => !fs.existsSync(path.join(shots, `${name}.png`)));
    if (missing.length) throw new Error(`Captures absentes : ${locale}/${missing.join(', ')} (lance capture-ios.sh)`);
    const forced = [...new Set(Object.values(listing.captures))].filter((name) => fs.existsSync(path.join(shots, `${name}.forced`)));
    if (forced.length && !draft) throw new Error(`Captures prises avec --force : ${locale}/${forced.join(', ')}. Refais-les entre 11 h 25 et 23 h 30, ou rends avec --draft.`);
  }
  const folderOf = (locale) => (draft ? path.join(SHEETS, listing.draft, locale) : path.join(ROOT, listing.folder, locale));
  // Tout ce qui est dans le dossier part avec les images (`deliver`). On n'efface que les noms
  // des anciennes listes ; un autre fichier est peut-être à quelqu'un : on s'arrête avant de rendre.
  const strangers = locales.flatMap((locale) => (fs.existsSync(folderOf(locale)) ? fs.readdirSync(folderOf(locale)) : [])
    .filter((name) => name !== '.DS_Store' && !listing.files.includes(name) && !listing.old.includes(name)).map((name) => `${locale}/${name}`));
  if (strangers.length) throw new Error(`Fichiers inattendus, à ranger ailleurs (rien n'est effacé) : ${strangers.join(', ')}`);
  for (const locale of locales) {
    const folder = folderOf(locale);
    const files = listing.files.map((name) => path.join(folder, name));
    for (const [index, file] of files.entries()) {
      await shoot(browser, listing.data(locale, index + 1, fibres), file, listing.options);
      const size = jpegSize(file).join(' × ');
      if (size !== listing.size) warn(`${path.relative(REPO, file)} : ${size} au lieu de ${listing.size}`);
    }
    for (const name of listing.old.filter((name) => fs.existsSync(path.join(folder, name)))) {
      fs.rmSync(path.join(folder, name));
      console.log(`  ancienne image retirée : ${locale}/${name}`);
    }
    await contactSheet(browser, files, path.join(SHEETS, `${listing.name}-${locale}.png`), listing.sheet);
    console.log(`✓ ${locale} : ${files.length} images ${listing.label}, planche build/verif/fiche/${listing.name}-${locale}.png`);
  }
  // La mer ne dépend pas de la langue.
  await checkSea(browser, listing.files.length, (rank) => listing.data(locales[0], rank, fibres), listing.options);
}

(async () => {
  symbols = renderSymbols();
  const browser = await launch();
  if (args.includes('--readme')) {
    const out = path.join(REPO, 'Resources/v2');
    for (const screen of README_SCREENS) {
      await shoot(browser, { ...build('en-US', screen), bare: true }, path.join(out, `${screen}.jpg`),
        { clip: { x: 0, y: 0, width: 800, height: 756 }, scale: 1.5 });
      console.log(`✓ Resources/v2/${screen}.jpg`);
    }
    // Bannière du README et aperçu social GitHub (1280 × 640).
    const hero = (width, height, desk, zoom) => ({
      ...build('en-US', 'today'),
      caption: ['HydroBar', 'Hydration in your menu bar. Native, private, and out of your way.'],
      hero: { width, height, desk, zoom, badges: ['macOS 15+', '9 languages', 'No account', 'No tracking'] },
    });
    await shoot(browser, hero(1600, 800, { width: 640, height: 720, top: 40, right: 56 }, 1.15),
      path.join(out, 'hero.jpg'), { width: 1600, height: 800, scale: 1.5 });
    console.log('✓ Resources/v2/hero.jpg');
    await shoot(browser, hero(1280, 640, { width: 520, height: 600, top: 20, right: 40 }, 0.95),
      path.join(out, 'social-preview.jpg'), { width: 1280, height: 640, scale: 1 });
    console.log('✓ Resources/v2/social-preview.jpg');
  } else {
    await renderListing(browser, args.includes('--ios') ? IPHONE : MAC);
  }
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
