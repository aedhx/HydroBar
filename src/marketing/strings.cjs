// Chaînes de l'app, lues dans le catalogue Localizable.xcstrings : les
// visuels affichent exactement les textes que l'app affiche.
const fs = require('fs');
const path = require('path');

const catalog = JSON.parse(fs.readFileSync(
  path.join(__dirname, '../HydroBar/HydroBarShared/Localizable.xcstrings'), 'utf8')).strings;

// Langue de la fiche App Store → langue de l'app, locale Intl, unité, premier jour de la
// semaine (0 : dimanche). Écrit ici, pas lu dans Node, dont les données diffèrent de celles
// d'Apple (lundi en Chine) : `DrinkShotsSeedTests` le compare au calendrier de l'app.
const LOCALES = {
  'en-US':   { app: 'en',      intl: 'en-US', unit: 'oz', firstDay: 0 },
  'fr-FR':   { app: 'fr',      intl: 'fr-FR', unit: 'cl', firstDay: 1 },
  'de-DE':   { app: 'de',      intl: 'de-DE', unit: 'cl', firstDay: 1 },
  'es-ES':   { app: 'es',      intl: 'es-ES', unit: 'cl', firstDay: 1 },
  'it':      { app: 'it',      intl: 'it-IT', unit: 'cl', firstDay: 1 },
  'ja':      { app: 'ja',      intl: 'ja-JP', unit: 'ml', firstDay: 0 },
  'nl-NL':   { app: 'nl',      intl: 'nl-NL', unit: 'cl', firstDay: 1 },
  'pt-BR':   { app: 'pt',      intl: 'pt-BR', unit: 'ml', firstDay: 0 },
  'zh-Hans': { app: 'zh-Hans', intl: 'zh-CN', unit: 'ml', firstDay: 0 },
};

/** Remplace %@, %lld, %1$@… comme String(format:). */
function format(template, args) {
  let next = 0;
  return template
    .replace(/%(\d+)\$(@|lld|d)/g, (_, n, __) => String(args[Number(n) - 1]))
    .replace(/%(@|lld|d)/g, () => String(args[next++]))
    .replace(/%%/g, '%');
}

function translator(locale) {
  const lang = LOCALES[locale].app;
  return (key, ...args) => {
    const entry = catalog[key];
    if (!entry && lang !== 'en') throw new Error(`Chaîne absente du catalogue : ${key}`);
    const unit = entry?.localizations?.[lang]?.stringUnit?.value
      ?? entry?.localizations?.en?.stringUnit?.value
      ?? key;
    return format(unit, args);
  };
}

/** Variante de pluriel du catalogue (`one` pour 1, sinon `other`), puis le formatage. */
function plural(locale, key, count) {
  const lang = LOCALES[locale].app;
  const entry = catalog[key]?.localizations?.[lang];
  const forms = entry?.variations?.plural;
  // Le japonais et le chinois n'ont qu'une forme, parfois écrite sans variantes.
  if (!forms && entry?.stringUnit) return format(entry.stringUnit.value, [count]);
  if (!forms) throw new Error(`Pluriel absent du catalogue : ${key} (${lang})`);
  const form = (count === 1 && forms.one) ? forms.one : forms.other;
  return format(form.stringUnit.value, [count]);
}

// Mêmes règles que AppUnit.format : décimales selon l'unité, séparateur de la locale.
const ML_PER = { ml: 1, cl: 10, L: 1000, oz: 29.5735295625 };
function amount(locale, ml, unit = LOCALES[locale].unit) {
  const value = ml / ML_PER[unit];
  const digits = unit === 'ml' ? 0 : unit === 'L' ? (value < 1 ? 2 : 1) : 1;
  const text = new Intl.NumberFormat(LOCALES[locale].intl, { maximumFractionDigits: digits }).format(value);
  return `${text} ${unit}`;
}

module.exports = { LOCALES, translator, plural, amount, ML_PER };
