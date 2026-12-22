#!/usr/bin/env node
// Rend toutes les icônes de HydroBar à partir de icon.html.
//
//   node src/marketing/render-icons.cjs
//
// Écrit l'icône iPhone (avec ses versions sombre et teintée), les quatre icônes du pack
// Soutien et leurs aperçus, l'icône Mac dans toutes ses tailles, et Resources/HydroBar-icon.png.
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const { chromium } = require('playwright');

const REPO = path.join(__dirname, '../..');
const IOS = path.join(REPO, 'src/HydroBar/HydroBariOS/Assets.xcassets');
const MAC = path.join(REPO, 'src/HydroBar/HydroBar/Assets.xcassets/AppIcon.appiconset');

// Les cinq ciels : l'orange de l'app, puis ceux du pack Soutien.
const SKIES = { Primary: 'f79a63', Night: '27306f', Lagoon: '8fd3b6', Amber: 'ffcf5c', Coral: 'f9b9a6' };

(async () => {
  const browser = await chromium.launch();
  const render = async (query, file, transparent = false) => {
    const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
    await page.goto(`file://${path.join(__dirname, 'icon.html')}?${query}`, { waitUntil: 'load' });
    await page.waitForTimeout(300);
    // Sans transparence, le PNG n'a pas de canal alpha : c'est exigé pour une icône iOS.
    await page.screenshot({ path: file, omitBackground: transparent });
    await page.close();
    console.log(`✓ ${path.relative(REPO, file)}`);
  };
  const resize = (from, side, to) => {
    if (from !== to) fs.copyFileSync(from, to);
    execFileSync('sips', ['-z', String(side), String(side), to], { stdio: 'ignore' });
  };

  for (const [name, sky] of Object.entries(SKIES)) {
    const file = name === 'Primary'
      ? path.join(IOS, 'AppIcon.appiconset/AppIcon-1024.png')
      : path.join(IOS, `AppIcon-${name}.appiconset/AppIcon-${name}.png`);
    await render(`sky=${sky}`, file);
    resize(file, 180, path.join(IOS, `AppIconPreview-${name}.imageset/AppIconPreview-${name}.png`));
  }
  // Mode sombre : un orange plus profond, pour rester visible sans éblouir.
  await render('sky=e0733a', path.join(IOS, 'AppIcon.appiconset/AppIcon-1024-dark.png'));
  await render('sky=1c1c1e&gray=1', path.join(IOS, 'AppIcon.appiconset/AppIcon-1024-tinted.png'));

  const mac = path.join(MAC, 'icon_1024x1024.png');
  await render(`sky=${SKIES.Primary}&mac=1&drop=0.76`, mac, true);
  for (const side of [16, 32, 64, 128, 256, 512]) resize(mac, side, path.join(MAC, `icon_${side}x${side}.png`));
  resize(mac, 512, path.join(REPO, 'Resources/HydroBar-icon.png'));
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
