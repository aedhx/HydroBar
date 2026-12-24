/*
 * Ce que convert.cjs doit refuser : un SVG retouché dans un éditeur ne doit
 * jamais perdre un tracé ni bouger sans que personne ne le voie.
 *
 *   node --test src/marketing/scenes/convert.test.cjs
 */
'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { read, normalize, checkPalettes } = require('./convert.cjs');

const PATH = '<path class="felt snow" d="M10 10L90 10L50 90Z"/>';
const DROP = '<image id="drop" x="300" y="818" width="132" height="187.6" href="FeltDrop.png"/>';
const PIECES = Array.from({ length: 31 }, (_, i) => `<g id="p${i + 1}" data-rank="${i + 1}">\n  ${PATH}\n</g>`);
const ROOT = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 1080" data-place="mountain">';

/** Un paysage minimal et juste, où l'on glisse une faute. */
const scene = ({ root = ROOT, decor = `<g>\n  ${PATH}\n</g>`, drop = DROP, extra = '' } = {}) =>
  `${root}\n<style>path{fill:currentColor}</style>\n${decor}\n${drop}\n${PIECES.join('\n')}\n${extra}</svg>\n`;
const refuses = (parts, reason) => assert.throws(() => read(scene(parts), 'mountain'), reason);

test('un paysage juste passe, avec tous ses tracés', () => {
  const { order, json } = read(scene(), 'mountain');
  assert.equal(order.length, 31);
  assert.equal(JSON.parse(json).layers.flatMap((layer) => layer.shapes ?? []).length, 32);
});

test('un commentaire ne se dessine pas', () => {
  const { json } = read(scene({ extra: `<!-- <g>${PATH}</g> -->` }), 'mountain');
  assert.equal(JSON.parse(json).layers.length, 33);
});

test('transform est refusé partout', () => {
  const moved = PATH.replace('<path', '<path transform="translate(5 5)"');
  refuses({ decor: `<g>${moved}</g>` }, /transform/);
  refuses({ decor: `<g>${moved.replaceAll('"', "'")}</g>` }, /transform/);
  refuses({ decor: `<g transform="scale(2)">${PATH}</g>` }, /transform/);
  refuses({ root: ROOT.replace('>', ' transform="rotate(3)">') }, /transform/);
  refuses({ drop: DROP.replace('<image', '<image transform="rotate(3)"') }, /transform/);
});

test('chaque <path> du fichier est converti, ou refusé', () => {
  refuses({ extra: PATH }, /hors d'un groupe/);
  refuses({ decor: `<g>${PATH}${PATH.replace('/>', '></path>')}</g>` }, /non converti/);
  refuses({ decor: `<g>${PATH}<circle cx="5" cy="5" r="5"></circle></g>` }, /non converti/);
});

test('après Z, seul M commence un tracé', () => {
  assert.equal(normalize('M10 10L90 10L50 90ZM20 20l5 5Z', 'essai').d, 'M10 10l80 0l-40 80ZM20 20l5 5Z');
  for (const d of ['M10 10L90 10ZL50 50', 'M10 10L90 10Zl5 5Z', 'M10 10L90 10ZC1 2 3 4 5 6', 'M10 10L90 10Zh5', 'M10 10L90 10ZZ', 'M10 10L90 10Z5 5']) {
    assert.throws(() => normalize(d, 'essai'), /après Z/, d);
  }
});

test('la goutte a quatre nombres, et tient dans le cadre', () => {
  refuses({ drop: DROP.replace(' width="132"', '') }, /goutte/);
  refuses({ drop: DROP.replace('x="300"', 'x="30O"') }, /goutte/);
  refuses({ drop: DROP.replace('x="300"', 'x=""') }, /goutte/);
  refuses({ drop: DROP.replace('height="187.6"', 'height="0"') }, /goutte/);
  refuses({ drop: DROP.replace('y="818"', 'y="1000"') }, /goutte/);
});

test('une couleur a trois valeurs, de 6 ou 8 chiffres hexadécimaux, ou null', () => {
  const palettes = JSON.parse(fs.readFileSync(path.join(__dirname, 'palettes.json'), 'utf8'));
  assert.doesNotThrow(() => checkPalettes(palettes));
  for (const tones of [['ffffff', 'ffffff'], ['ffffff', 'ffffff', 'ffffff', null], ['#ffffff', null, null], ['fff', null, null],
    ['+12345', null, null], ['ffffg0', null, null], ['fffffff', null, null], [undefined, null, null], 'ffffff']) {
    assert.throws(() => checkPalettes({ snow: tones }), /snow/, JSON.stringify(tones));
  }
  refuses({ decor: `<g>${PATH.replace('snow', 'constructor')}</g>` }, /rôle inconnu/);
});
