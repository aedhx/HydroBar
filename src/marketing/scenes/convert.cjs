#!/usr/bin/env node
/*
 * Des SVG des paysages (source) aux JSON embarqués dans l'app.
 *
 *   node src/marketing/scenes/convert.cjs           écrit les JSON
 *   node src/marketing/scenes/convert.cjs --check   vérifie, n'écrit rien
 *
 * Un SVG par lieu. Les calques vont du fond vers le premier plan :
 *   <g>                              le décor, présent dès le premier jour
 *   <g id="hut" data-rank="4">       une pièce et sa place dans le mois
 *   <image id="drop" x= y= …/>       la goutte de l'icône
 *   <path class="felt wood" d=…/>    une matière, puis un rôle de couleur
 * Les matières sont celles de `LandscapeArt.Kind`, les couleurs des trois
 * lumières sont dans palettes.json (matin, plein jour, soir).
 */
'use strict';
const fs = require('fs');
const path = require('path');

const SIDE = 1080;
/** Une pièce peut sortir un peu du cadre, comme une vague sort d'une carte. */
const BLEED = 90;
const MAX_BYTES = 60 * 1024;
const PIECES = 31;
const KINDS = ['sheet', 'felt', 'flat', 'thread', 'stitch', 'glow'];
const FOLDER = __dirname;
const OUT = path.join(__dirname, '../../HydroBar/HydroBarUI/Landscapes');

class SceneError extends Error {}
const refuse = (message) => { throw new SceneError(message); };

const palettes = JSON.parse(fs.readFileSync(path.join(FOLDER, 'palettes.json'), 'utf8'));

/** Un rôle : matin, plein jour, soir. `null` : il ne se voit pas dans cette lumière. */
function checkPalettes(all) {
  for (const [role, tones] of Object.entries(all)) {
    const isTone = (tone) => tone === null || (typeof tone === 'string' && /^(?:[0-9a-f]{6}|[0-9a-f]{8})$/i.test(tone));
    if (!Array.isArray(tones) || tones.length !== 3 || !tones.every(isTone)) {
      refuse(`palettes.json/${role} : il faut trois couleurs, de 6 ou 8 chiffres hexadécimaux, ou null`);
    }
  }
}

/** Seuls ces attributs ont un sens ici : `transform` ou `opacity` seraient perdus sans un mot. */
const KNOWN = {
  svg: ['xmlns', 'viewBox', 'data-place'],
  g: ['id', 'data-rank'],
  path: ['class', 'd', 'stroke-width'],
  image: ['id', 'x', 'y', 'width', 'height', 'href'],
};

function attributes(tag, text, where) {
  const found = [...text.matchAll(/([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g)].map(([, name, double, single]) => [name, double ?? single]);
  const unknown = found.find(([name]) => !KNOWN[tag].includes(name));
  if (unknown) refuse(`${where} : attribut ${unknown[0]} non pris en charge sur <${tag}>`);
  return Object.fromEntries(found);
}

const short = (value) => String(Math.round(value * 10) / 10);

/** Au pixel pour une montagne, au dixième pour un œil de marmotte. */
const FINE = 28;

/** Toute commande SVG sauf l'arc, réécrite en M, l, c et Z. */
function normalize(d, where) {
  const tokens = d.match(/[a-zA-Z]|-?\d*\.?\d+(?:e-?\d+)?/g) ?? [];
  const out = [];
  const points = [];
  let x = 0, y = 0, startX = 0, startY = 0, command = '', lastControl = null, index = 0;
  const number = () => {
    const value = Number(tokens[index++]);
    return Number.isFinite(value) ? value : refuse(`${where} : tracé illisible`);
  };
  const put = (letter, ...coordinates) => {
    for (let i = 0; i < coordinates.length; i += 2) points.push([coordinates[i], coordinates[i + 1]]);
    out.push([letter, coordinates]);
  };
  while (index < tokens.length) {
    // Z n'a pas de point courant : l'app n'accepte que M après lui.
    if (out.at(-1)?.[0] === 'Z' && !/m/i.test(tokens[index])) refuse(`${where} : « ${tokens[index]} » après Z, il faut M`);
    if (/[a-zA-Z]/.test(tokens[index])) command = tokens[index++];
    const upper = command.toUpperCase();
    const isRelative = command !== upper;
    const next = () => [number() + (isRelative ? x : 0), number() + (isRelative ? y : 0)];
    let control = null;
    if (upper === 'M' || upper === 'L') {
      [x, y] = next();
      put(upper, x, y);
      if (upper === 'M') { [startX, startY] = [x, y]; command = isRelative ? 'l' : 'L'; }
    } else if (upper === 'H') { x = number() + (isRelative ? x : 0); put('L', x, y);
    } else if (upper === 'V') { y = number() + (isRelative ? y : 0); put('L', x, y);
    } else if (upper === 'C' || upper === 'S') {
      const first = upper === 'C' ? next() : lastControl ? [2 * x - lastControl[0], 2 * y - lastControl[1]] : [x, y];
      control = next();
      const to = next();
      put('C', ...first, ...control, ...to);
      [x, y] = to;
    } else if (upper === 'Q') {
      const q = next(), to = next();
      put('C', x + (q[0] - x) * 2 / 3, y + (q[1] - y) * 2 / 3, to[0] + (q[0] - to[0]) * 2 / 3, to[1] + (q[1] - to[1]) * 2 / 3, ...to);
      [x, y] = to;
    } else if (upper === 'Z') { out.push(['Z', []]); [x, y] = [startX, startY];
    } else refuse(`${where} : commande ${command || '?'} non prise en charge`);
    lastControl = control;
  }
  if (out[0]?.[0] !== 'M') refuse(`${where} : tracé vide`);
  const span = (axis) => Math.max(...points.map((p) => p[axis])) - Math.min(...points.map((p) => p[axis]));
  const grid = Math.max(span(0), span(1)) > FINE ? 1 : 10;
  return { d: relative(out, (value) => Math.round(value * grid) / grid), points };
}

/** M absolu, puis l et c relatifs au point courant : un tiers de caractères en moins. */
function relative(commands, round) {
  let text = '', x = 0, y = 0;
  const pair = (one, other) => {
    const [dx, dy] = [short(one), short(other)];
    return dx + (dy.startsWith('-') ? '' : ' ') + dy;
  };
  for (const [letter, raw] of commands) {
    if (letter === 'Z') { text += 'Z'; continue; }
    const values = raw.map(round);
    if (letter === 'M') text += 'M' + pair(...values);
    else {
      const pairs = [];
      for (let i = 0; i < values.length; i += 2) pairs.push(pair(values[i] - x, values[i + 1] - y));
      text += letter.toLowerCase() + pairs.reduce((all, next) => all + (next.startsWith('-') ? '' : ' ') + next);
    }
    [x, y] = values.slice(-2);
  }
  return text;
}

function read(source, place) {
  checkPalettes(palettes);
  const svg = source.replace(/<!--[\s\S]*?-->/g, '');
  const colors = {};
  const layers = [];
  const ranks = new Map();
  let drops = 0, converted = 0;
  const { viewBox } = attributes('svg', svg.match(/<svg([^>]*)>/)?.[1] ?? '', place);
  if (viewBox !== `0 0 ${SIDE} ${SIDE}`) refuse(`${place} : viewBox « ${viewBox} », il faut « 0 0 ${SIDE} ${SIDE} »`);

  const SHAPE = /<(\w+)([^>]*?)\/>/g;
  const shapes = (body, where) => [...body.matchAll(SHAPE)].map(([, tag, text]) => {
    if (tag !== 'path') refuse(`${where} : <${tag}> non pris en charge, seulement <path>`);
    converted += 1;
    const attribute = attributes('path', text, where);
    const [kind, role, ...rest] = (attribute.class ?? '').split(' ');
    if (!KINDS.includes(kind) || rest.length) refuse(`${where} : matière inconnue « ${attribute.class} »`);
    if (!Object.hasOwn(palettes, role)) refuse(`${where} : rôle inconnu « ${role} »`);
    colors[role] = palettes[role];
    const { d, points } = normalize(attribute.d ?? '', where);
    // Une lueur s'éteint d'elle-même : elle peut dépasser.
    if (kind !== 'glow') for (const [x, y] of points) {
      if (x < -BLEED || y < -BLEED || x > SIDE + BLEED || y > SIDE + BLEED) refuse(`${where} : point hors du cadre (${short(x)}, ${short(y)})`);
    }
    const isLine = kind === 'thread' || kind === 'stitch';
    const width = attribute['stroke-width'] === undefined ? undefined : Number(attribute['stroke-width']);
    if (isLine !== (width > 0)) refuse(`${where} : un fil et une couture ont une épaisseur, et eux seuls`);
    return isLine ? { k: kind, c: role, w: width, d } : { k: kind, c: role, d };
  });

  const LAYER = /<g([^>]*)>([\s\S]*?)<\/g>|<image([^>]*?)\/>/g;
  for (const [, groupText, body, imageText] of svg.matchAll(LAYER)) {
    if (imageText !== undefined) {
      const attribute = attributes('image', imageText, `${place}/goutte`);
      const [x, y, width, height] = ['x', 'y', 'width', 'height'].map((name) => {
        const isNumber = /^-?\d+(\.\d+)?$/.test(attribute[name] ?? '');
        return isNumber ? Number(attribute[name]) : refuse(`${place}/goutte : ${name} « ${attribute[name]} », il faut un nombre`);
      });
      if (!(width > 0 && height > 0 && x >= 0 && y >= 0 && x + width <= SIDE && y + height <= SIDE)) refuse(`${place}/goutte : hors du cadre`);
      layers.push({ drop: { x, y, width, height } });
      drops += 1;
      continue;
    }
    const { id, 'data-rank': rank } = attributes('g', groupText, `${place}/groupe`);
    if (body.includes('<g')) refuse(`${place} : un groupe dans un groupe`);
    const layer = { shapes: shapes(body, `${place}/${id ?? 'décor'}`) };
    const rest = body.replace(SHAPE, '').trim();
    if (rest) refuse(`${place}/${id ?? 'décor'} : non converti, « ${rest.slice(0, 40)} » (un tracé se ferme par « /> »)`);
    if (!layer.shapes.length) refuse(`${place}/${id ?? 'décor'} : groupe vide`);
    if (id !== undefined) {
      if (ranks.has(id)) refuse(`${place} : « ${id} » dessiné deux fois`);
      ranks.set(id, Number(rank));
      layer.piece = id;
    } else if (rank !== undefined) refuse(`${place} : un rang sans identifiant`);
    layers.push(layer);
  }

  const rest = svg.replace(LAYER, '').replace(/<style>[\s\S]*?<\/style>|<svg[^>]*>|<\/svg>/g, '').trim();
  if (rest) refuse(`${place} : hors d'un groupe, « ${rest.slice(0, 40)} »`);
  const total = svg.match(/<path\b/g)?.length ?? 0;
  if (total !== converted) refuse(`${place} : ${converted} tracés convertis sur ${total}`);
  if (drops !== 1) refuse(`${place} : ${drops} goutte(s), il en faut une`);
  const sorted = [...ranks.values()].sort((a, b) => a - b);
  if (sorted.length !== PIECES || sorted.some((rank, i) => rank !== i + 1)) {
    refuse(`${place} : il faut ${PIECES} pièces de rangs 1 à ${PIECES}, trouvé ${sorted.join(' ')}`);
  }
  const order = [...ranks].sort((a, b) => a[1] - b[1]).map(([id]) => id);
  const sortedColors = Object.fromEntries(Object.keys(colors).sort().map((role) => {
    const [morning, day, evening] = colors[role];
    return [role, { morning, day, evening }];
  }));
  return { order, json: JSON.stringify({ place, order, colors: sortedColors, layers }) };
}

/** Les couleurs du plein jour dans le SVG : il s'ouvre tel quel dans un navigateur. */
function withPreview(svg) {
  const rules = Object.entries(palettes)
    .map(([role, [, day]]) => `.${role}{color:${day ? '#' + day : 'transparent'}}`).join('');
  const lines = 'path{fill:currentColor}.thread,.stitch{fill:none;stroke:currentColor;stroke-linecap:round}.stitch{stroke-dasharray:14 10}';
  return svg.replace(/<style>[\s\S]*?<\/style>/, `<style>${lines}${rules}</style>`);
}

function main() {
  const isCheck = process.argv.includes('--check');
  const files = fs.readdirSync(FOLDER).filter((name) => name.endsWith('.svg'));
  let failed = false;
  for (const file of files) {
    try {
      const svg = fs.readFileSync(path.join(FOLDER, file), 'utf8');
      const place = attributes('svg', svg.match(/<svg([^>]*)>/)?.[1] ?? '', file)['data-place'] ?? refuse(`${file} : data-place manquant`);
      const { order, json } = read(svg, place);
      const size = Buffer.byteLength(json);
      if (size >= MAX_BYTES) refuse(`${place} : ${size} octets, limite ${MAX_BYTES}`);
      const target = path.join(OUT, `landscape-${place}.json`);
      const preview = withPreview(svg);
      if (isCheck) {
        if (!fs.existsSync(target) || fs.readFileSync(target, 'utf8') !== json) refuse(`${place} : JSON pas à jour, relancer convert.cjs`);
        if (preview !== svg) refuse(`${place} : aperçu pas à jour, relancer convert.cjs`);
      } else {
        fs.mkdirSync(OUT, { recursive: true });
        fs.writeFileSync(target, json);
        fs.writeFileSync(path.join(FOLDER, file), preview);
      }
      console.log(`✓ ${place} : ${order.length} pièces, ${(size / 1024).toFixed(1)} Ko\n  ${order.join(' ')}`);
    } catch (error) {
      if (!(error instanceof SceneError)) throw error;
      console.error(`✗ ${error.message}`);
      failed = true;
    }
  }
  if (!files.length) { console.error('✗ aucun SVG'); failed = true; }
  process.exit(failed ? 1 : 0);
}

module.exports = { read, normalize, checkPalettes };
if (require.main === module) main();
