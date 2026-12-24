#!/usr/bin/env node
// Rend la matière du thème Feutrine de l'app (spec 2026-12-24 § 3), avec le
// pinceau de la fiche App Store (felt-store.js).
//
//   node src/marketing/render-theme-felt.cjs
//
// Écrit dans src/HydroBar/HydroBarUI/CardAssets.xcassets, vu par l'iPhone et le Mac :
// - FeltFibres : les brins emmêlés, en gris autour de 50 %, à fondre en « soft-light ».
//   Le relief est FeltTile, déjà là (render-cards.cjs) ;
// - FeltEdge9 à FeltEdge26 : une pièce aux coins de ce rayon et ses brins, en neuf
//   morceaux. L'app garde les coins et répète les bords, elle ne les étire pas ;
// - FeltCrest : le haut d'une vague, qui se répète d'un bord à l'autre.
// Les bords sont en gris moyen (un brin plus clair ou plus sombre s'en écarte) et
// transparents dehors : l'app met la couleur (HydroBarUI/FeltMaterial.swift).
//
// Tout est rendu et vérifié avant d'écrire. Une image identique n'est pas réécrite.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const { chromium } = require('playwright');

const OUT = path.join(__dirname, '../HydroBar/HydroBarUI/CardAssets.xcassets');
const SCALE = 3;
// Les cotes que FeltMaterial.swift connaît aussi, en points.
const TILE = 144;                 // la trame et les bords se répètent tous les 144 pt
const ROOM = 4;                   // la place des brins autour d'une pièce
const EDGES = { 9: 0.22, 14: 0.26, 18: 0.26, 22: 0.26, 26: 0.38 }; // rayon : longueur des brins
const CREST = { width: 288, height: 26, level: 15 };
const GRAY = '#808080';
// Un point gris : le pinceau veut des brins, la trame est coupée ici.
const BLANK = 'data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>';
const BUDGET = 600 * 1024;
const INFO = { info: { author: 'xcode', version: 1 } };

const writeIfChanged = (file, data) => {
  if (fs.existsSync(file) && fs.readFileSync(file).equals(Buffer.from(data))) return false;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, data);
  return true;
};
const write = ({ name, extension, data }) => {
  const folder = path.join(OUT, `${name}.imageset`);
  const contents = { images: [{ filename: `${name}.${extension}`, idiom: 'universal' }], ...INFO };
  const changed = [
    writeIfChanged(path.join(folder, `${name}.${extension}`), data),
    writeIfChanged(path.join(folder, 'Contents.json'), JSON.stringify(contents, null, 2) + '\n'),
  ].some(Boolean);
  console.log(`${changed ? '✓' : '='} ${name} : ${Math.round(data.length / 1024)} Ko${changed ? '' : ', inchangé'}`);
};

// En gris et transparence, peu de niveaux : un brin n'en demande pas plus, et le
// fichier est quatre fois plus petit.
const compact = (png) => {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'theme-'));
  const file = path.join(folder, 'image.png');
  fs.writeFileSync(file, png);
  const report = execFileSync('python3', ['-', file], { input: `
import sys
from PIL import Image
image = Image.open(sys.argv[1]).convert('RGBA')
gray, _, _, alpha = image.split()
step = lambda n: (lambda v: round(round(v * n / 255) * 255 / n))
alpha = alpha.point(step(15))
# 128 reste 128 : une pièce sans brin garde sa couleur.
gray = Image.composite(gray.point(lambda v: 128 + round((v - 128) / 8) * 8), Image.new('L', gray.size, 128), alpha.point(lambda v: 255 if v else 0))
Image.merge('LA', (gray, alpha)).save(sys.argv[1], optimize=True)
box = alpha.getbbox()
print(*(box or (0, 0, 0, 0)), *image.size)
` }).toString().trim().split(' ').map(Number);
  const data = fs.readFileSync(file);
  fs.rmSync(folder, { recursive: true });
  return { data, box: report.slice(0, 4), size: report.slice(4) };
};

const render = async (browser) => {
  const open = async (width, height, scale, url) => {
    const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: scale });
    page.on('pageerror', (error) => { throw error; });
    if (url) await page.goto(url, { waitUntil: 'load' });
    return page;
  };
  const file = (name) => `file://${path.join(__dirname, name)}`;

  const fibres = await open(TILE, TILE, SCALE, `${file('felt.html')}?part=fibres&side=${TILE}`);
  const images = [{ name: 'FeltFibres', extension: 'jpg', data: await fibres.screenshot({ type: 'jpeg', quality: 80 }) }];
  await fibres.close();

  // Dessine avec le pinceau de la fiche, sans trame ni ombre.
  const paint = async (width, height, draw, value) => {
    const page = await open(width, height, SCALE, file('felt.html'));
    await page.addStyleTag({ content: '.felt-layer { position: absolute; left: 0; top: 0 }' });
    await page.addScriptTag({ path: path.join(__dirname, 'felt-store.js') });
    await page.evaluate(`(${draw})(${JSON.stringify(value)})`);
    const data = await page.screenshot({ omitBackground: true });
    await page.close();
    return compact(data);
  };

  for (const [radius, hair] of Object.entries(EDGES)) {
    const side = TILE + 2 * (Number(radius) + ROOM);
    const { data, box, size } = await paint(side, side, async ({ side, room, radius, hair, gray, blank }) => {
      const felt = await FeltStore.painter({ width: side, height: side, origin: 0, fibres: { src: blank, side: 1 } });
      const inner = side - 2 * room;
      felt.piece(felt.layer(1), FeltStore.rounded({ x: room, y: room, width: inner, height: inner, radius }), gray,
        { hair, grain: 0, shadow: 0, seed: radius });
    }, { side, room: ROOM, radius: Number(radius), hair, gray: GRAY, blank: BLANK });
    if (box[2] <= box[0]) throw new Error(`FeltEdge${radius} : image vide.`);
    if (box[0] === 0 || box[1] === 0 || box[2] === size[0] || box[3] === size[1]) {
      throw new Error(`FeltEdge${radius} : des brins touchent le bord, augmenter ROOM.`);
    }
    images.push({ name: `FeltEdge${radius}`, extension: 'png', data });
  }

  // Le bord ondule un peu, sur des périodes entières de la bande : il se raccorde.
  const crest = await paint(CREST.width, CREST.height, async ({ width, height, level, gray, blank }) => {
    const felt = await FeltStore.painter({ width, height, origin: 0, fibres: { src: blank, side: 1 } });
    const turn = (x, times, phase) => Math.sin(x / width * 2 * Math.PI * times + phase);
    const edge = [];
    for (let x = -width; x <= 2 * width; x += 2) {
      edge.push([x, level + turn(x, 7, 0.4) * 0.6 + turn(x, 17, 2.1) * 0.6 + turn(x, 41, 5.2) * 0.4]);
    }
    felt.piece(felt.layer(1), [...edge, [2 * width, height + 60], [-width, height + 60]], gray,
      { edge, grain: 0, shadow: 0, seed: 3 });
  }, { ...CREST, gray: GRAY, blank: BLANK });
  if (crest.box[1] === 0) throw new Error('FeltCrest : des brins touchent le haut, descendre `level`.');
  images.push({ name: 'FeltCrest', extension: 'png', data: crest.data });
  return images;
};

(async () => {
  const browser = await chromium.launch();
  const images = await render(browser).finally(() => browser.close());
  const total = images.reduce((sum, { data }) => sum + data.length, 0);
  console.log(`Total : ${Math.round(total / 1024)} Ko`);
  if (total > BUDGET) throw new Error('Plus de 600 Ko : réduire TILE ou la qualité du JPEG.');
  images.forEach(write);
})().catch((e) => { console.error(e); process.exit(1); });
