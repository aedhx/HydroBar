// Contenu de chaque écran, dans une langue : textes de l'app (catalogue),
// quantités formatées comme dans l'app, dates et heures de la locale.
//
// Toutes les images racontent le même moment : celui des captures iPhone (jour et heure
// écrits par capture-ios.sh), avec les chiffres de demo.json.
const { LOCALES, translator, plural, amount } = require('./strings.cjs');
const captions = require('./captions.json');
// Les chiffres du journal des captures : `DrinkShotsSeedTests` les compare à DrinkDemo.
const demo = require('./demo.json');
const fs = require('fs');
const path = require('path');

// La version de l'app (MARKETING_VERSION du projet Xcode, comme upload-listing.sh).
function appVersion() {
  const pbx = fs.readFileSync(path.join(__dirname, '../HydroBar/HydroBar.xcodeproj/project.pbxproj'), 'utf8');
  const m = pbx.match(/MARKETING_VERSION = ([\d.]+);/);
  if (!m) throw new Error('MARKETING_VERSION introuvable dans project.pbxproj');
  return m[1];
}

// L'heure figée par capture-ios.sh (build/shots/ios/clock.txt, « HH:MM », 11:20), pour que
// le repère d'allure du popover suive la barre d'état de l'iPhone ; 11:20 sans ce fichier.
function shotClock() {
  try {
    const m = fs.readFileSync(path.join(__dirname, '../../build/shots/ios/clock.txt'), 'utf8').trim().match(/^(\d{1,2}):(\d{2})$/);
    if (m) return [Number(m[1]), Number(m[2])];
  } catch (e) { /* pas de fichier : valeur par défaut */ }
  return [11, 20];
}

// Le jour des captures (build/shots/ios/<langue>/date.txt, écrit avec la feuille Série) : la
// semaine des widgets dessinés commence le même jour, même si le rendu se fait le lendemain.
function shotDate(locale) {
  const file = path.join(__dirname, '../../build/shots/ios', locale, 'date.txt');
  const m = fs.existsSync(file) && fs.readFileSync(file, 'utf8').trim().match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!m) throw new Error(`Date des captures absente : ${file} (lance capture-ios.sh --screen streak)`);
  return new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
}

// Images Mac de la fiche, dans l'ordre. `bottle` ne sert qu'au README, `free` et
// `challenges` qu'à la fiche.
const SCREENS = ['today', 'free', 'notification', 'days', 'stats', 'challenges', 'everywhere'];
const README_SCREENS = ['today', 'notification', 'days', 'stats', 'bottle', 'everywhere'];

// Les symboles SF que l'interface redessinée utilise (symbols.swift les rend en masques).
const SYMBOLS = ['chart.bar.fill', 'gearshape.fill', 'briefcase', 'drop.fill', 'drop.fill@medium', 'chevron.right@semibold',
  'chevron.up', 'chevron.down', 'arrow.counterclockwise', 'chart.line.uptrend.xyaxis', 'checkmark.seal.fill',
  'line.3.horizontal.decrease.circle', 'gearshape', 'drop', 'cup.and.saucer', 'bell', 'keyboard', 'heart', 'plus',
  'magnifyingglass@medium', 'wifi@medium', 'battery.75percent@medium', 'chevron.up.chevron.down@semibold', 'chevron.down@semibold',
  'chevron.right@medium', 'drop.fill@semibold', 'bubbles.and.sparkles.fill@semibold', 'cup.and.saucer.fill@semibold', 'mug.fill@semibold',
  'drop.halffull@semibold', 'waterbottle.fill@semibold', 'takeoutbag.and.cup.and.straw.fill@semibold', 'fork.knife@semibold'];

// DrinkCatalog.builtIns : clé du nom, symbole, teinte (DrinkPalette), part comptée, traits.
const DRINKS = [
  ['Water', 'drop.fill', '#0a84ff', 1], ['Sparkling Water', 'bubbles.and.sparkles.fill', '#64d2ff', 1],
  ['Tea / Herbal Tea', 'cup.and.saucer.fill', '#d9a441', 0.9, 'Caffeine'], ['Coffee', 'mug.fill', '#a9744f', 0.8, 'Caffeine'],
  ['Milk', 'drop.halffull', '#efe3c8', 0.9], ['Juice', 'waterbottle.fill', '#ff9f0a', 0.8, 'Sugar'],
  ['Soda', 'takeoutbag.and.cup.and.straw.fill', '#ff453a', 0.6, 'Sugar'], ['Soup / Broth', 'fork.knife', '#8fa98a', 0.9],
];

// « Options » est un libellé système des notifications macOS, absent du
// catalogue de l'app.
const OPTIONS = {
  'en-US': 'Options', 'fr-FR': 'Options', 'de-DE': 'Optionen', 'es-ES': 'Opciones', it: 'Opzioni',
  ja: 'オプション', 'nl-NL': 'Opties', 'pt-BR': 'Opções', 'zh-Hans': '选项',
};
// Quantités de démonstration : celles des captures iPhone (demo.json), en ml. En onces, des
// valeurs rondes dans l'unité.
function sample(locale) {
  const oz = LOCALES[locale].unit === 'oz';
  const { goal, presets, logged } = oz ? demo.oz : demo.metric;
  const ml = (x) => (oz ? x * 29.5735295625 : x);
  const target = ml(goal);
  return { presets: presets.map(ml), target, current: target * demo.percent / 100, bottle: ml(presets[2]), logged };
}

/** Les six onglets de la fenêtre de réglages (SettingsTab), et le titre de la page ouverte. */
function settingsTabs(t, page) {
  const tabs = [['General', 'gearshape'], ['Hydration', 'drop'], ['Drinks', 'cup.and.saucer'],
    ['Reminders', 'bell'], ['Shortcuts', 'keyboard'], ['Support', 'heart']];
  return { title: t(page), tabs: tabs.map(([key, icon]) => ({ label: t(key), icon, selected: key === page })) };
}

function build(locale, screen, { day = new Date(2026, 11, 23), clock = [11, 20] } = {}) {
  const t = translator(locale);
  const intl = LOCALES[locale].intl;
  const fmt = (ml) => amount(locale, ml);
  const s = sample(locale);
  const back = (n) => new Date(day.getFullYear(), day.getMonth(), day.getDate() - n);
  const at = (hour, minute = 0) => new Date(day.getFullYear(), day.getMonth(), day.getDate(), hour, minute);
  // « 08:00 » en français, « 8:00 AM » en anglais, comme `.dateTime.hour().minute()`.
  const time = (d) => new Intl.DateTimeFormat(intl, { timeStyle: 'short' }).format(d);
  const percent = (x, options) => new Intl.NumberFormat(intl, { style: 'percent', ...options }).format(x);

  const common = {
    locale, screen, lang: LOCALES[locale].app,
    caption: captions[locale][screen],
    // L'horloge de la barre des menus : « mer. 11:20 », « Mi. 11:20 », « 水 11:20 ».
    clock: `${new Intl.DateTimeFormat(intl, { weekday: 'short' }).format(day)}${intl === 'de-DE' ? '.' : ''} ${time(at(...clock))}`,
    popover: {
      title: t('Today'),
      statsTitle: t('Statistics'),
      percent: `${demo.percent}%`,
      progress: s.current / s.target,
      pace: Math.min(1, Math.max(0, ((clock[0] + clock[1] / 60) - 8) / 14)),
      amounts: `${fmt(s.current)} / ${fmt(s.target)}`,
      paceCaption: t('On track'),
      streak: plural(locale, '%lld regular days', demo.streak),
      chip: `${t('Work Day')} · ${time(at(8))}–${time(at(22))}`,
      presets: s.presets.map(fmt),
      hold: t('Hold to Add'),
      log: t("Today's log (%lld)", s.logged),
      // ChallengeCardMac : le défi de l'image iPhone 5 (« Sans soda », jour 4 sur 7, trois
      // jours validés, deux jours de marge).
      challenge: {
        name: t('No Soda'),
        days: ['done', 'done', 'done', 'open', 'future', 'future', 'future'],
        status: t('Day %lld of 7', 4),
        rule: t('No Soda from the drinks list, with at least one drink during the day. For your own sugary drinks, see Less Sugar.'),
        margin: plural(locale, '%lld days of margin left', 2),
        giveUp: t('Give Up'),
      },
      reset: t('Reset my day'),
    },
  };

  switch (screen) {
    case 'notification': {
      return { ...common, notification: {
        app: 'HydroBar',
        title: 'HydroBar',
        body: t('%@ of %@ · %@ to go by %@.', fmt(s.current), fmt(s.target), fmt(s.target - s.current), time(at(22))),
        when: new Intl.RelativeTimeFormat(intl, { numeric: 'auto' }).format(0, 'second'),
        options: OPTIONS[locale],
        actions: [...s.presets.map((p) => '+' + fmt(p)), t('Other Amount…'), t('Snooze 1 Hour')],
      } };
    }
    case 'days': {
      // Réglages › Rappels (RemindersSettingsPage), du haut de la page : la frise des deux
      // types de journée, puis les cartes. La cadence est l'un des choix du menu.
      const hour = (n) => new Intl.DateTimeFormat(intl, { hour: 'numeric' }).format(at(n))
        .replace(/^0(?=\d$)/, intl === 'it-IT' ? '' : '0'); // « 6 » en italien, comme dans l'app
      return { ...common, settings: {
        ...settingsTabs(t, 'Reminders'),
        timeline: {
          hours: [0, 6, 12, 18].map((n) => ({ at: n, label: hour(n) })),
          work: { label: t('Work Day'), start: 8, end: 22, every: 30 },
          off: { label: t('Day Off'), start: 10, end: 22, every: 90 },
        },
        enableReminders: t('Enable reminders'), cadence: t('30 min'),
        thisMac: t('On this Mac'),
        thisMacHelp: t('Turns off reminders and the weekly summary here only. Your other devices keep theirs.'),
        activeHours: t('Active hours'), from: time(at(8)), to: t('to'), until: time(at(22)),
        adapt: t('Adapt to my pace'),
        adaptHelp: t("Reminders stop once your goal is reached, come a bit sooner when you're behind, and space out when you don't respond."),
        lastCall: t('Last call'), lastCallHelp: t("One hour before your day ends, if your goal isn't reached yet."),
        calls: t('Hold during calls'), weekly: t('Weekly summary'),
        pause: t('Pause reminders'), pauseMenu: t('Pause…'),
        dnd: t('Do Not Disturb Mode'),
        focusLink: t('Choose per Focus in System Settings › Focus › Focus Filters'),
      } };
    }
    case 'free':
      // Réglages › Boissons (DrinksSettingsPage) : tout est là, sans rien à acheter.
      return { ...common, settings: {
        ...settingsTabs(t, 'Drinks'),
        drinks: DRINKS.map(([name, symbol, tint, share, trait]) => ({
          name: t(name), symbol: `${symbol}@semibold`, tint, hideable: name !== 'Water',
          detail: [t('Counts as %@', percent(share)), ...(trait ? [t(trait)] : [])].join(' · '),
        })),
        footer: t("Hidden drinks no longer appear when you add a drink. Water can't be hidden."),
        mine: t('My Drinks'), add: t('New Drink'),
      } };
    case 'stats': {
      // Le haut du tableau de bord (StatisticsView) sur 30 j, la période par défaut : barre de
      // requête, chiffres clés, Volume, Calendrier. Les trente jours de demo.json.
      const { shares, average, total, goalDays, eligibleDays, deltaPercent } = demo.month;
      const [averageValue, averageUnit] = fmt(average * s.target).split(' ');
      const [totalValue, totalUnit] = fmt(total * s.target).split(' ');
      const first = back(shares.length - 1);
      // Axe de Volume, comme sur la capture iPhone : 0, 200 et 400 cl (0, 50 et 100 oz).
      const top = LOCALES[locale].unit === 'oz' ? 100 / demo.oz.goal : 2;
      const week = new Intl.Locale(intl);
      const firstDay = ((week.getWeekInfo ? week.getWeekInfo() : week.weekInfo) || { firstDay: 1 }).firstDay % 7; // 0 = dimanche
      const narrow = new Intl.DateTimeFormat(intl, { weekday: 'narrow' });
      const dayMonth = new Intl.DateTimeFormat(intl, { day: 'numeric', month: 'short' });
      return { ...common, stats: {
        periods: ['7 d', '30 d', '3 mo', '6 mo', '1 yr'].map((k) => t(k)), selected: 1,
        kpis: {
          average: { title: t('Average'), value: averageValue, unit: averageUnit,
            detail: t('%@ vs previous period', percent(deltaPercent / 100, { signDisplay: 'always' })) },
          total: { title: t('Total'), value: totalValue, unit: totalUnit },
          goal: { title: t('Goal Reached'), value: t('%@ / %@', goalDays.toLocaleString(intl), eligibleDays.toLocaleString(intl)) },
        },
        volumeTitle: t('Volume'), calendarTitle: t('Calendar'),
        shares, top, ticks: [0, 0.5, 1].map((k) => ({ at: k, label: fmt(s.target * top * k).split(' ')[0] })),
        // DashboardAxis : toutes les semaines, comptées depuis la fin de la période.
        xLabels: [28, 21, 14, 7].map((n) => shares.length - n).map((i) => ({ at: i, label: dayMonth.format(back(shares.length - 1 - i)) })),
        header: Array.from({ length: 7 }, (_, i) => narrow.format(new Date(2026, 8, 6 + firstDay + i))),
        lead: (first.getDay() - firstDay + 7) % 7,
        less: t('Less'), more: t('More'),
      } };
    }
    case 'bottle': {
      const drunk = s.bottle / 2;
      return { ...common, bottle: {
        status: t('%@ left in your bottle', fmt(s.bottle - drunk)),
        marks: ['¼', '½', '¾', t('Done')],
        reached: 2,
        fraction: 0.5,
      } };
    }
    case 'everywhere':
      return { ...common, menu: {
        version: `${t('Version')} ${appVersion()}`,
        add: s.presets.map((p) => t('Add %@', fmt(p))),
        undo: t('Undo'),
        dayOff: t('Today Is a Day Off'),
        pause: t('Pause Reminders'),
        shortcuts: t('Keyboard Shortcuts'),
        settings: t('Settings…'),
        about: t('About'),
        repo: t('View Repository'),
        quit: t('Quit'),
      }, widget: { presets: s.presets.map((p) => '+' + fmt(p)) } };
    default:
      return common;
  }
}

// Écrans iPhone, dans l'ordre de la fiche : [nom du fichier de sortie, capture du
// simulateur utilisée]. Les trois premiers décident presque tout : l'accroche, la
// gratuité, les boissons. « everywhere » n'a pas de capture : planche dessinée.
const IOS_SCREENS = [['today', 'today'], ['free', 'today'], ['drinks', 'drinks'], ['adapt', 'adapt'],
  ['challenges', 'challenges'], ['streak', 'streak'], ['dashboard', 'dashboard'], ['everywhere', null]];

// Phrases Siri de l'app (AppShortcuts.xcstrings), « ${applicationName} » remplacé.
const shortcuts = JSON.parse(fs.readFileSync(
  path.join(__dirname, '../HydroBar/HydroBarIntents/AppShortcuts.xcstrings'), 'utf8')).strings;
function siriPhrase(locale, key) {
  const lang = LOCALES[locale].app;
  const value = lang === 'en' ? key : shortcuts[key]?.localizations?.[lang]?.stringUnit?.value;
  if (!value) throw new Error(`Phrase Siri absente : ${key} (${lang})`);
  return value.replace('${applicationName}', 'HydroBar');
}

// Planche « Partout » (écran 8) : widgets d'écran d'accueil (HydroBarWidget.swift, iosBody),
// commande du Centre de contrôle (AddWaterControl.swift) et la phrase Siri de
// LogPresetIntent. Tout montre le même moment, celui des captures : 75 % de l'objectif, touches 20/50/75 cl (8/16/24 oz, 200/500/750 ml), série de 14 jours.
function board(locale) {
  const intl = LOCALES[locale].intl;
  const fmt = (ml) => amount(locale, ml);
  const s = sample(locale);
  const today = shotDate(locale);
  // Les 7 derniers jours, en part de l'objectif : ceux du journal des captures.
  const ratios = demo.month.shares.slice(-7);
  const week = ratios.map((ratio, i) => {
    const date = new Date(today.getFullYear(), today.getMonth(), today.getDate() - (6 - i));
    return { initial: new Intl.DateTimeFormat(intl, { weekday: 'narrow' }).format(date).toUpperCase(), ratio };
  });
  return {
    percent: `${Math.round((s.current / s.target) * 100)}%`,
    progress: s.current / s.target,
    current: fmt(s.current), target: fmt(s.target),
    streak: demo.streak, week,
    keys: s.presets.map((p) => '+' + fmt(p)),
    control: '+' + fmt(s.presets[0]),
    ask: siriPhrase(locale, 'Add water in ${applicationName}'),
  };
}

// L'image Mac de rang `rank`, au jour et à l'heure des captures : l'iPhone posé à côté du
// Mac (`everywhere`) et la carte du mois (`stats`) sont de vraies images de l'app.
function buildMac(locale, rank, fibres) {
  const name = SCREENS[rank - 1];
  const shot = { everywhere: 'today', stats: 'month' }[name];
  return {
    ...build(locale, name, { day: shotDate(locale), clock: shotClock() }),
    mac: { name, rank, fibres, shot: shot && `../../build/shots/ios/${locale}/${shot}.png` },
  };
}

// Même contenu que le popover du Mac (écran 2), avec les légendes iPhone. L'écran 6
// ajoute la carte « 7 jours réguliers » rendue par l'app (capture-ios.sh, card).
function buildIos(locale, rank, fibres) {
  const [name, capture] = IOS_SCREENS[rank - 1];
  const image = (file) => `../../build/shots/ios/${locale}/${file}.png`;
  return {
    ...build(locale, 'today', { day: shotDate(locale), clock: shotClock() }),
    // L'image 2 a le même texte sur les deux fiches.
    caption: captions[locale][name === 'free' ? 'free' : `iphone_${name}`],
    ios: { name, rank, fibres, shot: capture && image(capture), card: name === 'streak' ? image('card') : null },
    ...(name === 'everywhere' ? { board: board(locale) } : {}),
  };
}

module.exports = { SCREENS, README_SCREENS, IOS_SCREENS, SYMBOLS, build, buildMac, buildIos };
