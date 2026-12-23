#!/bin/bash
# Captures App Store de l'iPhone, prises au simulateur avec les arguments de
# débogage du build Debug (voir docs/TESTFLIGHT_IOS.md, « Arguments de lancement
# de débogage »).
#
#   src/marketing/capture-ios.sh [--only <langue>[,<langue>…]] [--screen <écran>] [--force]
#
# Sortie : build/shots/ios/<langue fastlane>/<écran>.png (hors git).
# Écrans : today drinks adapt challenges streak dashboard, et card : la carte de
# partage « 7 jours réguliers », rendue par l'app (-HBCards export), pas une capture ;
# avec elle, month.png : la carte « Ce mois-ci », pour le tableau de bord du Mac.
# « today » est en disposition Essentiel ; les autres, en Complet.
# Barre d'état : 11:20, toujours (lisible pareil en 12 h et en 24 h). -HBDrinksAt 11:20
# place la démo avant (dernière prise 25 min avant) et, en Debug, fige aussi l'heure
# de l'allure dans l'app (`displayedNow` : repère de l'anneau, « Dans les temps »,
# heure du formulaire de boisson oubliée) : 75 % à 11:20 se lit « Dans les temps »,
# comme le popover de l'écran 2 (clock.txt). Lancer entre 11 h 25 et 23 h 30 : avant
# 11 h 20, la démo et l'allure retomberaient sur l'heure réelle (rien dans le futur) ;
# près de minuit, le jour changerait pendant l'exécution. Hors de cette fenêtre le
# script s'arrête, sauf avec --force : chaque image prise ainsi laisse un témoin
# <écran>.forced, et render.cjs refuse alors le rendu définitif.
# --only / --screen : les autres langues ou écrans gardent leur ancienne capture.
# La capture brute contient la barre d'état (heure, réseau, batterie). Le simulateur
# y dessine l'îlot dynamique une fois sur deux : le gabarit en pose un par-dessus,
# aux mêmes cotes.
# (L'écran 2 « gratuit » reprend la capture `today` ; l'écran 8
# « partout » est une planche dessinée par template-ios.html, sans capture.)
#
# Seul le simulateur dédié « HydroBar Shots » est créé, démarré et utilisé ;
# les autres simulateurs ne sont jamais touchés.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
BUNDLE="com.adxcool.HydroBar"
SIM_NAME="HydroBar Shots"
APP="build/dd-sim/Build/Products/Debug-iphonesimulator/HydroBar.app"
OUT="build/shots/ios"

USAGE="Usage : $0 [--only <langue>[,<langue>…]] [--screen <écran>] [--force]"
ONLY=""; SCREEN=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --only|--screen)
      if [ $# -lt 2 ] || [ -z "$2" ] || [[ "$2" == --* ]]; then echo "$1 attend une valeur. $USAGE" >&2; exit 2; fi
      if [ "$1" = "--only" ]; then ONLY="$2"; else SCREEN="$2"; fi
      shift 2;;
    --force) FORCE=1; shift;;
    *) echo "$USAGE" >&2; exit 2;;
  esac
done

SCREENS_ALL=(today drinks adapt challenges streak dashboard card)
if [ -n "$SCREEN" ] && [[ ! " ${SCREENS_ALL[*]} " =~ " $SCREEN " ]]; then
  echo "Écran inconnu : $SCREEN (attendu : ${SCREENS_ALL[*]})" >&2; exit 2
fi

# Langue fastlane : langue de l'app, locale (src/marketing/strings.cjs, LOCALES).
LANGS=(
  "en-US en en_US oz" "fr-FR fr fr_FR cl" "de-DE de de_DE cl" "es-ES es es_ES cl" "it it it_IT cl"
  "ja ja ja_JP ml" "nl-NL nl nl_NL cl" "pt-BR pt pt_BR ml" "zh-Hans zh-Hans zh_CN ml"
)

# Langues demandées : à valider avant tout (build, simulateur).
for wanted in ${ONLY//,/ }; do
  KNOWN=0
  for entry in "${LANGS[@]}"; do [ "${entry%% *}" = "$wanted" ] && KNOWN=1; done
  if [ "$KNOWN" = 0 ]; then
    echo "Langue inconnue : $wanted (attendu : $(for e in "${LANGS[@]}"; do printf '%s ' "${e%% *}"; done))" >&2; exit 2
  fi
done

# Heure affichée, la même pour toutes les langues, puis fenêtre de prise de vue.
CLOCK="11:20"
NOW_HM="$(date +%H:%M)"
MINUTES=$((10#${NOW_HM%:*} * 60 + 10#${NOW_HM#*:}))
OUTSIDE=0
if [ "$MINUTES" -lt 685 ] || [ "$MINUTES" -gt 1410 ]; then
  OUTSIDE=1
  if [ "$FORCE" = 1 ]; then
    # L'app part dans un fuseau où il est 13 h : le journal et l'allure se lisent à
    # $CLOCK. Des images de travail quand même, jamais celles de la fiche.
    SHIFT=$((13 - 10#$(date -u +%H)))
    if [ "$SHIFT" -gt 0 ]; then export SIMCTL_CHILD_TZ="Etc/GMT-$SHIFT"; else export SIMCTL_CHILD_TZ="Etc/GMT+$((-SHIFT))"; fi
    echo "WARN : il est $NOW_HM, hors de 11:25-23:30 (--force) : app lancée dans le fuseau $SIMCTL_CHILD_TZ, images de travail." >&2
  else
    echo "Il est $NOW_HM : hors de 11:25-23:30, l'app ne peut pas afficher $CLOCK (rien dans le futur). Relance dans la fenêtre, ou avec --force." >&2
    exit 3
  fi
fi
if [ -n "$ONLY" ] || [ -n "$SCREEN" ]; then
  echo "WARN : passage partiel ; les autres langues/écrans gardent leur ancienne capture." >&2
fi

# Heure de la barre d'état : simctl n'accepte qu'une date ISO complète, en UTC avec
# millisecondes (« 11:20 » seul est refusé et laisse l'heure réelle). On convertit
# 11:20 locale d'aujourd'hui en UTC ; le simulateur l'affiche à l'heure locale.
STATUS_TIME="$(date -u -r "$(date -j -f '%Y-%m-%d %H:%M:%S' "$(date +%Y-%m-%d) $CLOCK:00" +%s)" +%Y-%m-%dT%H:%M:00.000Z)"

# Arguments communs : accueil terminé, synchro à l'arrêt, eau agitée (vivante),
# style de cartes par défaut. -HBWaveEnergy 0.4 : vagues bien visibles sans déborder.
# Le journal (-HBDrinks) dépend de l'écran : voir screen_args.
# -usageReasonAsked, -supportNudgeShown : sans les plaques « Qu'est-ce qui vous amène ? »
# et Soutien, qui passeraient sous l'anneau. -celebratedMilestones : les jalons de ce
# journal sont déjà fêtés, sinon leur carte s'ouvrirait par-dessus Aujourd'hui.
COMMON=(-milestonesSeeded YES -celebratedMilestones "(firstRing,days7,days30)"
  -hasCompletedOnboarding YES -usageReasonAsked YES -supportNudgeShown YES -HBSync off -HBDrinksAt "$CLOCK" -HBWaveEnergy 0.4)

# Arguments par écran (choisis après essais, voir le rapport de la tâche).
screen_args() {
  case "$1" in
    # L'anneau, la série, la ligne du journal et les touches (disposition Essentiel).
    today)      echo "-HBDrinks shots -HBScreen today";;
    # Journal du jour, formulaire d'ajout ouvert : le choix de la boisson (pastilles
    # nommées), et chaque prise avec sa part d'eau (« +25 cl · compte 20 cl »).
    drinks)     echo "-HBDrinks shots -HBScreen log -HBLog form";;
    # Plaque Sport (séance de 45 min) sur Aujourd'hui : juste en toute saison, quand
    # « 31 °C » jurerait avec une date d'hiver. Pastille de série masquée : elle
    # pousserait la plaque sous les touches.
    adapt)      echo "-HBDrinks shots -HBScreen today -HBBonus workout -showStreak NO";;
    # Défi « sans soda » au jour 4 (trois jours validés), feuille de détail en grand.
    challenges) echo "-HBDrinks shots -HBScreen today -HBChallenge noSoda:4 -HBChallengeDetail large";;
    # La série calme : 31 jours réguliers, la règle (la moitié de l'objectif), la grâce, la pause.
    streak)     echo "-HBDrinks shots -HBScreen streak";;
    # La carte de partage : l'app l'écrit dans ses Documents.
    card)       echo "-HBDrinks shots -HBCards export";;
    # Tableau de bord sur un an : le même journal que les autres écrans.
    dashboard)  echo "-HBDrinks shots -HBPage dashboard -HBDashboard period=year";;
  esac
}
# La disposition d'Aujourd'hui ne passe pas par un argument de lancement (voir
# docs/TESTFLIGHT_IOS.md) : on l'écrit dans les réglages de l'app, avant chaque
# lancement. C'est `TodayLayout.essential.encoded()`. Sans valeur : Complet.
ESSENTIAL='{"hidden":["bonus","challenge","drinks","log"],"order":["drinks","streak","challenge","bonus","log"]}'
# Même chemin pour les touches suggérées (« 25 cl · Café revient souvent ») : le journal
# de démonstration (DrinkDemo.yearLog) en propose une, refusée ici d'avance.
SUGGESTIONS="coffee:250,sparkling:330,tea:250,juice:250,soup:250,6D1F0C2E-0000-4000-8000-000000000001:300"
for ml in $(seq 100 10 700); do SUGGESTIONS="$SUGGESTIONS,water:$ml"; done
prepare() {
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl spawn "$UDID" defaults write "$BUNDLE" dismissedPresetSuggestions -string "$SUGGESTIONS"
  if [ "$1" = today ]; then
    xcrun simctl spawn "$UDID" defaults write "$BUNDLE" todayLayout -string "$ESSENTIAL"
  else
    xcrun simctl spawn "$UDID" defaults delete "$BUNDLE" todayLayout 2>/dev/null || true
  fi
}
# La capture est faite. Seulement alors : le témoin d'un ancien --force s'en va, et la
# date de l'app est notée (les widgets dessinés de l'écran 8 suivent la feuille Série).
captured() {
  if [ "$OUTSIDE" = 0 ]; then rm -f "$OUT/$folder/$s.forced"; fi
  if [ "$s" = streak ]; then app_date > "$OUT/$folder/date.txt"; fi
  echo "$folder/$s"
}
app_date() { if [ -n "${SIMCTL_CHILD_TZ:-}" ]; then TZ="$SIMCTL_CHILD_TZ" date +%F; else date +%F; fi; }
settle() { case "$1" in dashboard) echo 8;; *) echo 5;; esac; }

# 1. Simulateur dédié.
UDID="$(xcrun simctl list devices | grep -F "$SIM_NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)"
if [ -z "$UDID" ]; then
  RUNTIME="$(xcrun simctl list runtimes -j | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["runtimes"] if x["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS") and x["isAvailable"]]; print(max(r,key=lambda x:[int(n) for n in x["version"].split(".")])["identifier"])')"
  UDID="$(xcrun simctl create "$SIM_NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max "$RUNTIME")"
  echo "Simulateur créé : $UDID"
fi
STATE="$(xcrun simctl list devices | grep -F "$UDID" | head -1)"
case "$STATE" in *Booted*) ;; *) xcrun simctl boot "$UDID";; esac
xcrun simctl bootstatus "$UDID" -b >/dev/null
# Batterie pleine sans l'éclair de la charge (« discharging » à 100 %).
status_bar() {
  xcrun simctl status_bar "$UDID" override --time "$STATUS_TIME" --dataNetwork wifi --wifiMode active \
    --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100
}
status_bar
# Apparence sombre : Réglages suit le système (SettingsSheet), les autres écrans
# sont déjà sombres ; l'ensemble des captures a ainsi le même thème.
xcrun simctl ui "$UDID" appearance dark

# 2. Build simulateur, toujours (incrémental : rapide si rien n'a changé), pour
# ne jamais photographier une app périmée.
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim \
  CODE_SIGNING_ALLOWED=NO > build/capture-xcodebuild.log 2>&1 \
  || { tail -20 build/capture-xcodebuild.log >&2; echo "Build simulateur en échec" >&2; exit 1; }
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
# Premier lancement à froid (après installation) : plus lent que les suivants. On le
# fait une fois à blanc, sinon la première capture montre l'écran de lancement vide.
xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" "${COMMON[@]}" -HBDrinks shots >/dev/null
sleep 10

# 3. Autorisations : aucune alerte système ne doit apparaître.
for service in notifications health location photos; do
  xcrun simctl privacy "$UDID" grant "$service" "$BUNDLE" 2>/dev/null || true
done

# 4. Langue × écran.
SCREENS=("${SCREENS_ALL[@]}")
[ -n "$SCREEN" ] && SCREENS=("$SCREEN")
# L'heure affichée, pour le repère d'allure du popover de l'écran 2 (render.cjs --ios).
mkdir -p "$OUT"
echo "$CLOCK" > "$OUT/clock.txt"
FAILED=0
CARDS="$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)/Documents/cards"
for entry in "${LANGS[@]}"; do
  read -r folder lang locale unit <<<"$entry"
  [ -n "$ONLY" ] && [[ ",$ONLY," != *",$folder,"* ]] && continue
  mkdir -p "$OUT/$folder"
  for s in "${SCREENS[@]}"; do
    prepare "$s"
    rm -rf "$CARDS"
    [ "$OUTSIDE" = 1 ] && touch "$OUT/$folder/$s.forced"
    # shellcheck disable=SC2046
    xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" \
      -AppleLanguages "($lang)" -AppleLocale "$locale" -selectedUnit "$unit" \
      "${COMMON[@]}" $(screen_args "$s") >/dev/null
    if [ "$s" = card ]; then
      # La dernière carte écrite est month-all-levels : les autres sont alors entières.
      for _ in $(seq 1 60); do [ -f "$CARDS/month-all-levels.png" ] && break; sleep 0.5; done
      sleep 1
      # `month` : la carte « Ce mois-ci » du même journal, pour l'image Mac du tableau de bord.
      if cp "$CARDS/milestone-FeltNumeral7.png" "$OUT/$folder/card.png" && cp "$CARDS/month.png" "$OUT/$folder/month.png"; then captured
      else echo "WARN : carte absente : $folder" >&2; FAILED=1; fi
      continue
    fi
    sleep "$(settle "$s")"
    status_bar
    if LOG="$(xcrun simctl io "$UDID" screenshot "$OUT/$folder/$s.png" 2>&1)"; then captured
    else echo "WARN : capture en échec : $folder/$s : $LOG" >&2; FAILED=1; fi
  done
done
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
prepare reset
xcrun simctl spawn "$UDID" defaults delete "$BUNDLE" dismissedPresetSuggestions 2>/dev/null || true
exit "$FAILED"
