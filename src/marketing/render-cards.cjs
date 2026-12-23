#!/usr/bin/env node
// Rend les images des cartes de partage à partir de felt.html et de
// assets/drop.png (la goutte de l'icône).
//
//   node src/marketing/render-cards.cjs
//
// Écrit src/HydroBar/HydroBarUI/CardAssets.xcassets : la trame de feutrine, les
// chiffres et l'anneau des jalons, la goutte. À relancer si l'icône change.
//
// Tout est rendu et vérifié avant d'écrire : police absente, image vide ou
// dessin coupé par le bord, le script s'arrête et les images en place restent.
// Une image identique à celle du dépôt n'est pas réécrite.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const REPO = path.join(__dirname, '../..');
const OUT = path.join(REPO, 'src/HydroBar/HydroBarUI/CardAssets.xcassets');
const TILE = 432;
const NUMERALS = { 7: 760, 30: 600, 100: 500, 365: 455 };
const DROP = 560;
const BUDGET = 1.5 * 1024 * 1024;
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

const render = async (browser) => {
  const shoot = async (query, width, height, options) => {
    const page = await browser.newPage({ viewport: { width, height } });
    await page.goto(`file://${path.join(__dirname, 'felt.html')}?${query}`, { waitUntil: 'load' });
    // Sans elle, les chiffres seraient dessinés dans une police du système.
    const hasFont = await page.evaluate(async () => {
      const faces = await document.fonts.load('800 100px Bricolage').catch(() => []);
      return faces.length > 0 && faces.every((face) => face.status === 'loaded');
    });
    if (!hasFont) throw new Error(`${query} : la police Bricolage de felt.html n'est pas chargée.`);
    // Une image absente n'est pas un vide : le navigateur dessine son icône brisée.
    const missing = await page.evaluate(async () => {
      const sources = [...document.querySelectorAll('image')].map((element) => element.href.baseVal);
      const loaded = await Promise.all(sources.map((source) => {
        const image = new Image();
        image.src = source;
        return image.decode().then(() => true, () => false);
      }));
      return sources.filter((_, index) => !loaded[index]);
    });
    if (missing.length > 0) throw new Error(`${query} : image introuvable, ${missing.join(', ')}.`);
    await page.waitForTimeout(300);
    const data = await page.screenshot(options);
    await page.close();
    return data;
  };
  // L'image relue pixel par pixel : le cadre de son dessin, le dessin coupé à
  // ce cadre, et l'écart entre son gris le plus sombre et le plus clair.
  const inspect = async (data, type = 'png') => {
    const page = await browser.newPage();
    const result = await page.evaluate(async (source) => {
      const image = new Image();
      image.src = source;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = image.width;
      canvas.height = image.height;
      const context = canvas.getContext('2d');
      context.drawImage(image, 0, 0);
      const { data: pixels } = context.getImageData(0, 0, image.width, image.height);
      let [left, top, right, bottom] = [image.width, image.height, -1, -1];
      let [dark, light] = [255, 0];
      for (let y = 0; y < image.height; y += 1) {
        for (let x = 0; x < image.width; x += 1) {
          const start = (y * image.width + x) * 4;
          if (pixels[start + 3] < 8) continue;
          left = Math.min(left, x); right = Math.max(right, x);
          top = Math.min(top, y); bottom = Math.max(bottom, y);
          dark = Math.min(dark, pixels[start]); light = Math.max(light, pixels[start]);
        }
      }
      if (right < 0) return { isEmpty: true };
      const cut = document.createElement('canvas');
      cut.width = right - left + 1;
      cut.height = bottom - top + 1;
      cut.getContext('2d').drawImage(image, -left, -top);
      return {
        isEmpty: false,
        touchesEdge: left === 0 || top === 0 || right === image.width - 1 || bottom === image.height - 1,
        contrast: light - dark, url: cut.toDataURL('image/png'), width: cut.width, height: cut.height,
      };
    }, `data:image/${type};base64,${data.toString('base64')}`);
    await page.close();
    return result;
  };
  // Les bords transparents d'un chiffre sont coupés : son cadre est son dessin.
  const trimmed = async (name, query) => {
    const drawing = await inspect(await shoot(query, 1200, 800, { omitBackground: true }));
    if (drawing.isEmpty) throw new Error(`${name} : image vide.`);
    if (drawing.touchesEdge) throw new Error(`${name} : le dessin touche le bord de la page, il est peut-être coupé.`);
    console.log(`  ${name} : ${drawing.width} × ${drawing.height}`);
    return { name, extension: 'png', data: Buffer.from(drawing.url.split(',')[1], 'base64') };
  };

  // La trame remplit son carré et la goutte son cadre : seul le vide se vérifie.
  const tile = await shoot(`part=tile&side=${TILE}`, TILE * 3, TILE * 3, {
    type: 'jpeg', quality: 90, clip: { x: TILE, y: TILE, width: TILE, height: TILE },
  });
  if ((await inspect(tile, 'jpeg')).contrast < 20) throw new Error('FeltTile : trame unie, le filtre n\'a rien dessiné.');
  const images = [{ name: 'FeltTile', extension: 'jpg', data: tile }];
  for (const [text, size] of Object.entries(NUMERALS)) {
    images.push(await trimmed(`FeltNumeral${text}`, `part=numeral&text=${text}&size=${size}`));
  }
  images.push(await trimmed('FeltNumeral1', 'part=ring'));
  const drop = await shoot(`part=drop&height=${DROP}`, Math.round(DROP * 644 / 916), DROP, { omitBackground: true });
  if ((await inspect(drop)).isEmpty) throw new Error('FeltDrop : image vide.');
  images.push({ name: 'FeltDrop', extension: 'png', data: drop });
  return images;
};

(async () => {
  const browser = await chromium.launch();
  const images = await render(browser).finally(() => browser.close());
  const total = images.reduce((sum, { data }) => sum + data.length, 0);
  console.log(`Total : ${Math.round(total / 1024)} Ko`);
  if (total > BUDGET) throw new Error('Plus de 1,5 Mo : réduire TILE, DROP ou la qualité du JPEG.');
  writeIfChanged(path.join(OUT, 'Contents.json'), JSON.stringify(INFO, null, 2) + '\n');
  images.forEach(write);
})().catch((e) => { console.error(e); process.exit(1); });
