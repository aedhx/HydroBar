// Fabrique la feutrine du site : texture, bords déchirés, ombres, coutures, goutte.
//
//   node src/marketing/render-site-felt.cjs <goutte.png>
//
// Écrit dans src/website/assets/felt/. Tout se répète horizontalement sans raccord
// visible (bruit « stitch » pavé par feTile, vagues périodiques), pour qu'une même
// bande serve à toutes les largeurs d'écran. Les couleurs viennent de la page : la
// texture n'est que de l'ombre et de la lumière, les bords et coutures des masques.
const path = require('path'), fs = require('fs'), os = require('os');
const { execFileSync } = require('child_process');
const { chromium } = require('playwright');

const OUT = path.join(__dirname, '../website/assets/felt');
const TILE = 480;            // texture, en px CSS
const W = 1600, H = 120;     // bande de bord, en px CSS
const SHAPES = {             // périodes entières sur W
  a: (x) => 46 + 17 * Math.sin(x / W * 4 * Math.PI + .6) + 7 * Math.sin(x / W * 10 * Math.PI + 1.9),
  b: (x) => 46 + 15 * Math.sin(x / W * 6 * Math.PI + 2.4) + 8 * Math.sin(x / W * 8 * Math.PI + .4),
};

const texture = `<svg xmlns="http://www.w3.org/2000/svg" width="${TILE}" height="${TILE}"><defs>
<filter id="f" x="${-TILE}" y="${-TILE}" width="${3 * TILE}" height="${3 * TILE}" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
<feTurbulence x="0" y="0" width="${TILE}" height="${TILE}" type="fractalNoise" baseFrequency=".5 .58" numOctaves="4" seed="29" stitchTiles="stitch"/>
<feTile result="n"/>
<feDiffuseLighting in="n" surfaceScale="1" diffuseConstant="1.14" lighting-color="#fff"><feDistantLight azimuth="235" elevation="58"/></feDiffuseLighting>
</filter></defs><rect x="${-TILE}" y="${-TILE}" width="${3 * TILE}" height="${3 * TILE}" filter="url(#f)"/></svg>`;

// Les fibres : un grand flottement, puis un effilochage fin.
const fray = `<filter id="fray" x="${-W}" y="-60" width="${3 * W}" height="${H + 120}" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
<feTurbulence x="0" y="-60" width="${W}" height="${H + 120}" type="fractalNoise" baseFrequency=".09" numOctaves="2" seed="8" stitchTiles="stitch"/><feTile result="w"/>
<feDisplacementMap in="SourceGraphic" in2="w" scale="5" result="e"/>
<feTurbulence x="0" y="-60" width="${W}" height="${H + 120}" type="fractalNoise" baseFrequency=".6" numOctaves="2" seed="31" stitchTiles="stitch"/><feTile result="f"/>
<feDisplacementMap in="e" in2="f" scale="6"/></filter>`;
const line = (f, dy = 0) => { let d = ''; for (let x = -W; x <= 2 * W; x += 8) d += `${d ? 'L' : 'M'}${x} ${(f(x) + dy).toFixed(2)}`; return d; };
const strip = (body, defs = '') => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><defs>${fray}${defs}</defs>${body}</svg>`;
const edge = (f) => strip(`<path d="${line(f)}V${H + 40}H${-W}z" fill="#000" filter="url(#fray)"/>`);
const shade = (f) => strip(`<path d="${line(f, -5)}V${H + 60}H${-W}z" fill="#050d29" fill-opacity=".5" filter="url(#b)"/>`,
  `<filter id="b" x="${-W}" y="-60" width="${3 * W}" height="${H + 120}" filterUnits="userSpaceOnUse"><feGaussianBlur stdDeviation="8"/></filter>`);
// 80 points exactement sur une période : le tireté se raccorde lui aussi.
const stitch = (f) => {
  let len = 0, prev = null;
  for (let x = 0; x <= W; x += 1) { const y = f(x); if (prev !== null) len += Math.hypot(1, y - prev); prev = y; }
  const step = len / 64;
  let d = ''; for (let x = 0; x <= W; x += 4) d += `${d ? 'L' : 'M'}${x} ${(f(x) + 17).toFixed(2)}`;
  return strip(`<g fill="none" stroke="#000" stroke-width="3.6" stroke-linecap="round" stroke-dasharray="${(step * .56).toFixed(3)} ${(step * .44).toFixed(3)}" stroke-dashoffset="${(-step * .22).toFixed(3)}"><path d="${d}"/></g>`);
};

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'felt-'));
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch();
  const shot = async (name, svg, width, height, scale) => {
    const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: scale });
    await page.setContent(`<style>*{margin:0}svg{display:block}</style>${svg}`);
    await page.screenshot({ path: path.join(tmp, `${name}.png`), omitBackground: true });
    await page.close();
  };
  await shot('texture', texture, TILE, TILE, 1); // affichée à 384 px : 1,25 px par point
  for (const [k, f] of Object.entries(SHAPES)) {
    await shot(`edge-${k}`, edge(f), W, H, 1.5);
    await shot(`shade-${k}`, shade(f), W, H, .5);
    await shot(`stitch-${k}`, stitch(f), W, H, 1.5);
  }
  await browser.close();
  // Le gris devient de l'ombre (noir) et de la lumière (blanc) transparentes.
  execFileSync('python3', ['-', tmp, OUT, process.argv[2] || ''], { stdio: ['pipe', 'inherit', 'inherit'], input: `
import sys, os
from PIL import Image, ImageStat, ImageChops
tmp, out, drop = sys.argv[1:4]
g = Image.open(f'{tmp}/texture.png').convert('L')
m = ImageStat.Stat(g).mean[0]
a = g.point(lambda v: round(255 * ((m - v) / m * .9 if v < m else (v - m) / (255 - m) * .2)))
ink = g.point(lambda v: 255 if v >= m else 0)
Image.merge('RGBA', (ink, ink, ink, a)).save(f'{out}/felt.webp', quality=1, alpha_quality=12, method=6)
for k in 'ab':
    for n, q in (('edge', 70), ('shade', 60), ('stitch', 70)):
        Image.open(f'{tmp}/{n}-{k}.png').save(f'{out}/{n}-{k}.webp', quality=q, alpha_quality=q, method=6)
if drop:
    d = Image.open(drop).convert('RGBA')
    d.resize((420, round(d.height * 420 / d.width)), Image.LANCZOS).save(f'{out}/drop.webp', quality=84, alpha_quality=90, method=6)
print('gris moyen', round(m))
` });
  fs.rmSync(tmp, { recursive: true });
  for (const f of fs.readdirSync(OUT)) console.log(f, Math.round(fs.statSync(path.join(OUT, f)).size / 1024), 'Ko');
})();
