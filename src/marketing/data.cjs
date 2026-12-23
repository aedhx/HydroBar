// Contenu de chaque écran, dans une langue : textes de l'app (catalogue),
// quantités formatées comme dans l'app, dates et heures de la locale.
const { LOCALES, translator, plural, amount } = require('./strings.cjs');
const captions = require('./captions.json');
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

// Les six jours avant aujourd'hui dans le journal des captures (DrinkDemo.shotsWeek).
function shotsWeek() {
  const swift = fs.readFileSync(path.join(__dirname, '../HydroBar/HydroBarCore/DrinkBreakdown.swift'), 'utf8');
  const m = swift.match(/static let shotsWeek: \[Double\] = \[([\d., ]+)\]/);
  const week = m ? m[1].split(',').map(Number) : [];
  if (week.length !== 6 || week.some(Number.isNaN)) throw new Error('DrinkDemo.shotsWeek introuvable dans DrinkBreakdown.swift');
  return week;
}

const SCREENS = ['today', 'notification', 'days', 'stats', 'challenges', 'everywhere'];
// Images du README : « bottle » y reste (mode gourde), « challenges » n'y est pas.
const README_SCREENS = ['today', 'notification', 'days', 'stats', 'bottle', 'everywhere'];

// « Options » est un libellé système des notifications macOS, absent du
// catalogue de l'app.
const OPTIONS = {
  'en-US': 'Options', 'fr-FR': 'Options', 'de-DE': 'Optionen', 'es-ES': 'Opciones', it: 'Opzioni',
  ja: 'オプション', 'nl-NL': 'Opties', 'pt-BR': 'Opções', 'zh-Hans': '选项',
};
// Durée « 1 h 30 min », comme DateComponentsFormatter en style court.
const NINETY_MINUTES = {
  'en-US': '1 hr, 30 min', 'fr-FR': '1 h 30 min', 'de-DE': '1 Std., 30 Min.', 'es-ES': '1 h y 30 min',
  it: '1 h e 30 min', ja: '1時間30分', 'nl-NL': '1 uur, 30 min.', 'pt-BR': '1 h e 30 min', 'zh-Hans': '1小时30分钟',
};

// Quantités de démonstration : 75 % de l'objectif, comme les captures iPhone (150 cl, 1 500 ml
// ou 48 oz sur 64 oz). En onces, des valeurs rondes : 8, 16 et 24 oz.
function sample(locale) {
  const oz = LOCALES[locale].unit === 'oz';
  const o = 29.5735295625;
  return oz
    ? { presets: [8 * o, 16 * o, 24 * o], target: 64 * o, current: 48 * o, offGoal: 48 * o, bottle: 24 * o }
    : { presets: [200, 500, 750], target: 2000, current: 1500, offGoal: 1500, bottle: 750 };
}

function build(locale, screen, { paceAt = [15, 20] } = {}) {
  const t = translator(locale);
  const intl = LOCALES[locale].intl;
  const fmt = (ml) => amount(locale, ml);
  const s = sample(locale);
  const at = (h, m = 0) => new Date(2026, 9, 13, h, m); // mardi 13 octobre 2026
  const time = (d) => new Intl.DateTimeFormat(intl, { hour: 'numeric', minute: '2-digit' }).format(d);
  const pct = Math.floor((s.current / s.target) * 100);

  const common = {
    locale, screen, lang: LOCALES[locale].app,
    caption: captions[locale][screen],
    clock: new Intl.DateTimeFormat(intl, { weekday: 'short', hour: 'numeric', minute: '2-digit' }).format(at(15, 20)),
    popover: {
      title: t('Today'),
      statsTitle: t('Statistics'),
      percent: `${pct}%`,
      progress: s.current / s.target,
      pace: Math.min(1, Math.max(0, ((paceAt[0] + paceAt[1] / 60) - 8) / 14)),
      amounts: `${fmt(s.current)} / ${fmt(s.target)}`,
      paceCaption: t('On track'),
      chip: `${t('Work Day')} · ${time(at(8))}–${time(at(22))}`,
      presets: s.presets.map(fmt),
      hold: t('Hold to Add'),
      // Le journal des captures iPhone : 6 prises, 5 en onces.
      log: t("Today's log (%lld)", LOCALES[locale].unit === 'oz' ? 5 : 6),
      // ChallengeCardMac : « 5 jours réguliers », jour 4 sur 7, trois jours validés, 2 jours de marge.
      challenge: {
        name: t('5 Steady Days'),
        days: ['done', 'done', 'done', 'open', 'future', 'future', 'future'],
        status: t('Day %lld of 7', 4),
        rule: t("At least half of the day's goal."),
        margin: plural(locale, '%lld days of margin left', 2),
        giveUp: t('Give Up'),
      },
      reset: t('Reset my day'),
    },
  };

  switch (screen) {
    case 'notification': {
      const current = s.target * 0.625;
      return { ...common, notification: {
        app: 'HydroBar',
        title: 'HydroBar',
        body: t('%@ of %@ · %@ to go by %@.', fmt(current), fmt(s.target), fmt(s.target - current), time(at(22))),
        when: new Intl.RelativeTimeFormat(intl, { numeric: 'auto' }).format(0, 'second'),
        options: OPTIONS[locale],
        actions: [...s.presets.map((p) => '+' + fmt(p)), t('Other Amount…'), t('Snooze 1 Hour')],
      } };
    }
    case 'days': {
      const weekdays = [1, 2, 3, 4, 5, 6, 0].map((d) => ({
        label: new Intl.DateTimeFormat(intl, { weekday: 'short' }).format(new Date(2026, 9, 11 + d)),
        off: d === 0 || d === 6,
      }));
      // Réglages › Rappels, tel qu'il s'ouvre dans la version du Mac App Store :
      // la frise des deux types de journée, puis les cartes, jusqu'aux jours off.
      const minutes = (n) => new Intl.NumberFormat(intl, { style: 'unit', unit: 'minute', unitDisplay: 'short' }).format(n);
      const hour = (h) => new Intl.DateTimeFormat(intl, { hour: 'numeric' }).format(at(h));
      return { ...common, settings: {
        tabs: [['General', 'gear'], ['Hydration', 'drop'], ['Reminders', 'bell'], ['Shortcuts', 'keyboard']]
          .map(([key, icon]) => ({ label: t(key), icon, selected: key === 'Reminders' })),
        title: t('Reminders'),
        timeline: {
          hours: [0, 6, 12, 18].map((h) => ({ at: h, label: hour(h) })),
          work: { label: t('Work Day'), start: 8, end: 22, every: 45 },
          off: { label: t('Day Off'), start: 10, end: 22, every: 90 },
        },
        enableReminders: t('Enable reminders'), cadence: minutes(45),
        activeHours: t('Active hours'), from: time(at(8)), to: t('to'), until: time(at(22)),
        adapt: t('Adapt to my pace'),
        adaptHelp: t("Reminders stop once your goal is reached, come a bit sooner when you're behind, and space out when you don't respond."),
        lastCall: t('Last call'), lastCallHelp: t("One hour before your day ends, if your goal isn't reached yet."),
        calls: t('Hold during calls'), weekly: t('Weekly summary'),
        pause: t('Pause reminders'), pauseMenu: t('Pause…'),
        dnd: t('Do Not Disturb Mode'),
        focusLink: t('Choose per Focus in System Settings › Focus › Focus Filters'),
        enable: t('Different settings on days off'),
        today: t('Today'), work: t('Work Day'), off: t('Day Off'),
        myDays: t('My days off'), weekdays,
      } };
    }
    case 'stats': {
      // Le haut du tableau de bord (StatisticsView) sur 30 j, la période par défaut : barre de
      // requête, chiffres clés, Volume, Calendrier. Trente jours jusqu'à aujourd'hui (mardi
      // 13 octobre) ; chaque jour est un ratio de l'objectif, et aujourd'hui est à 75 %.
      const ratios = [0.95, 1.1, 0.8, 1.0, 1.25, 0.7, 0.45, 1.05, 1.0, 0.85, 1.15, 1.0, 0.6, 0.9, 1.1,
        1.0, 0, 1.05, 1.2, 0.8, 1.0, 1.1, 0.65, 1.0, 1.05, 0.9, 1.15, 1.0, 0.85, 0.75];
      if (ratios.length !== 30) throw new Error('30 jours attendus');
      const start = new Date(2026, 8, 14);
      const days = ratios.map((r, i) => ({ date: new Date(2026, 8, 14 + i), ratio: r, today: i === 29 }));
      const total = ratios.reduce((a, r) => a + r * s.target, 0);
      const goalDays = ratios.filter((r) => r >= 1).length;
      const [avgValue, avgUnit] = fmt(total / 30).split(' ');
      const [totalValue, totalUnit] = fmt(total).split(' ');
      const delta = new Intl.NumberFormat(intl, { style: 'percent', signDisplay: 'always' }).format(0.08);
      // Axe Y du Volume : 0, la moitié de l'objectif, l'objectif (nombres sans unité).
      const ticks = [0, 0.5, 1].map((k) => fmt(s.target * k).split(' ')[0]);
      const loc = new Intl.Locale(intl);
      const firstDay = ((loc.getWeekInfo ? loc.getWeekInfo() : loc.weekInfo) || { firstDay: 1 }).firstDay % 7; // 0 = dimanche
      const lead = (start.getDay() - firstDay + 7) % 7;
      const header = Array.from({ length: 7 }, (_, i) => new Intl.DateTimeFormat(intl, { weekday: 'narrow' }).format(new Date(2026, 8, 6 + firstDay + i)));
      const dayMonth = (d) => new Intl.DateTimeFormat(intl, { day: 'numeric', month: 'short' }).format(d);
      return { ...common, stats: {
        periods: ['7 d', '30 d', '3 mo', '6 mo', '1 yr'].map((k) => t(k)), selected: 1,
        kpis: {
          average: { title: t('Average'), value: avgValue, unit: avgUnit, detail: t('%@ vs previous period', delta) },
          total: { title: t('Total'), value: totalValue, unit: totalUnit },
          goal: { title: t('Goal Reached'), value: t('%@ / %@', goalDays.toLocaleString(intl), (30).toLocaleString(intl)) },
        },
        volumeTitle: t('Volume'), calendarTitle: t('Calendar'),
        ratios, ticks,
        xLabels: [0, 7, 14, 21, 28].map((i) => ({ at: i, label: dayMonth(new Date(2026, 8, 14 + i)) })),
        header, lead, days: days.map((x) => ({ ratio: x.ratio, today: x.today })),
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
      }, widget: {
        title: t('Today'),
        presets: s.presets.slice(0, 2).map((p) => '+' + fmt(p)),
      } };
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
  const ratios = [...shotsWeek(), s.current / s.target];
  const week = ratios.map((ratio, i) => {
    const date = new Date(today.getFullYear(), today.getMonth(), today.getDate() - (6 - i));
    return { initial: new Intl.DateTimeFormat(intl, { weekday: 'narrow' }).format(date).toUpperCase(), ratio };
  });
  return {
    percent: `${Math.round((s.current / s.target) * 100)}%`,
    progress: s.current / s.target,
    current: fmt(s.current), target: fmt(s.target),
    streak: 14, week,
    keys: s.presets.map((p) => '+' + fmt(p)),
    control: '+' + fmt(s.presets[0]),
    ask: siriPhrase(locale, 'Add water in ${applicationName}'),
  };
}

// Même contenu que le popover du Mac (écran 2), avec les légendes iPhone. L'écran 6
// ajoute la carte « 7 jours réguliers » rendue par l'app (capture-ios.sh, card).
function buildIos(locale, rank, fibres) {
  const [name, capture] = IOS_SCREENS[rank - 1];
  const image = (file) => `../../build/shots/ios/${locale}/${file}.png`;
  return {
    ...build(locale, 'today', { paceAt: shotClock() }),
    caption: captions[locale][`iphone_${name}`],
    ios: { name, rank, fibres, shot: capture && image(capture), card: name === 'streak' ? image('card') : null },
    ...(name === 'everywhere' ? { board: board(locale) } : {}),
  };
}

module.exports = { SCREENS, README_SCREENS, IOS_SCREENS, build, buildIos };
