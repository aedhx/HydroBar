#!/usr/bin/env node
// Rend les images des cartes de partage à partir de felt.html et de
// assets/drop.png (la goutte de l'icône).
//
//   node src/marketing/render-cards.cjs
//
// Écrit src/HydroBar/HydroBarUI/CardAssets.xcassets : la trame de feutrine, les
// chiffres et l'anneau des jalons, la goutte. À relancer si l'icône change.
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

const write = (name, extension, data) => {
  const folder = path.join(OUT, `${name}.imageset`);
  fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(path.join(folder, `${name}.${extension}`), data);
  const contents = { images: [{ filename: `${name}.${extension}`, idiom: 'universal' }], ...INFO };
  fs.writeFileSync(path.join(folder, 'Contents.json'), JSON.stringify(contents, null, 2) + '\n');
  console.log(`✓ ${name} : ${Math.round(data.length / 1024)} Ko`);
  return data.length;
};

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, 'Contents.json'), JSON.stringify(INFO, null, 2) + '\n');
  const browser = await chromium.launch();
  const shoot = async (query, width, height, options) => {
    const page = await browser.newPage({ viewport: { width, height } });
    await page.goto(`file://${path.join(__dirname, 'felt.html')}?${query}`, { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.load('800 100px Bricolage'));
    await page.waitForTimeout(300);
    const data = await page.screenshot(options);
    await page.close();
    return data;
  };
  // Les bords transparents d'un chiffre sont coupés : son cadre est son dessin.
  const trim = async (png) => {
    const page = await browser.newPage();
    const url = await page.evaluate(async (source) => {
      const image = new Image();
      image.src = source;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = image.width;
      canvas.height = image.height;
      const context = canvas.getContext('2d');
      context.drawImage(image, 0, 0);
      const { data } = context.getImageData(0, 0, image.width, image.height);
      let [left, top, right, bottom] = [image.width, image.height, 0, 0];
      for (let y = 0; y < image.height; y += 1) {
        for (let x = 0; x < image.width; x += 1) {
          if (data[(y * image.width + x) * 4 + 3] < 8) continue;
          left = Math.min(left, x); right = Math.max(right, x);
          top = Math.min(top, y); bottom = Math.max(bottom, y);
        }
      }
      const cut = document.createElement('canvas');
      cut.width = right - left + 1;
      cut.height = bottom - top + 1;
      cut.getContext('2d').drawImage(image, -left, -top);
      return { url: cut.toDataURL('image/png'), width: cut.width, height: cut.height };
    }, `data:image/png;base64,${png.toString('base64')}`);
    await page.close();
    console.log(`  ${url.width} × ${url.height}`);
    return Buffer.from(url.url.split(',')[1], 'base64');
  };

  let total = write('FeltTile', 'jpg', await shoot(`part=tile&side=${TILE}`, TILE * 3, TILE * 3, {
    type: 'jpeg', quality: 90, clip: { x: TILE, y: TILE, width: TILE, height: TILE },
  }));
  for (const [text, size] of Object.entries(NUMERALS)) {
    total += write(`FeltNumeral${text}`, 'png',
      await trim(await shoot(`part=numeral&text=${text}&size=${size}`, 1200, 800, { omitBackground: true })));
  }
  total += write('FeltNumeral1', 'png', await trim(await shoot('part=ring', 1200, 800, { omitBackground: true })));
  const width = Math.round(DROP * 644 / 916);
  total += write('FeltDrop', 'png', await shoot(`part=drop&height=${DROP}`, width, DROP, { omitBackground: true }));
  await browser.close();
  console.log(`Total : ${Math.round(total / 1024)} Ko`);
  if (total > BUDGET) throw new Error('Plus de 1,5 Mo : réduire TILE, DROP ou la qualité du JPEG.');
})().catch((e) => { console.error(e); process.exit(1); });
