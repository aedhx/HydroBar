#!/bin/bash
# Captures App Store de l'iPhone, prises au simulateur avec les arguments de
# débogage du build Debug (voir docs/TESTFLIGHT_IOS.md, « Arguments de lancement
# de débogage »).
#
#   src/marketing/capture-ios.sh [--only <langue>] [--screen <écran>] [--force]
#
# Sortie : build/shots/ios/<langue fastlane>/<écran>.png (hors git).
# Écrans : today drinks adapt challenges streak dashboard.
# Barre d'état : 11:20, toujours (lisible pareil en 12 h et en 24 h). -HBDrinksAt 11:20
# place la démo avant (dernière prise 25 min avant) et, en Debug, fige aussi l'heure
# de l'allure dans l'app (`displayedNow` : repère de l'anneau, « Dans les temps »,
# heure du formulaire de boisson oubliée) : 75 % à 11:20 se lit « Dans les temps »,
# comme le popover de l'écran 2 (clock.txt). Lancer entre 11 h 25 et 23 h 30 : avant
# 11 h 20, la démo et l'allure retomberaient sur l'heure réelle (rien dans le futur) ;
# près de minuit, le jour changerait pendant l'exécution. Hors de cette fenêtre le
# script s'arrête, sauf avec --force.
# --only / --screen : les autres langues ou écrans gardent leur ancienne capture.
# La capture brute contient la barre d'état (heure, réseau, batterie) et, si le
# simulateur la dessine, l'îlot dynamique : le gabarit peut les recadrer ou les
# recouvrir ; le script reprend la capture quand l'îlot apparaît à contretemps.
# (L'écran 2 « gratuit » est composé depuis la capture `today` ; l'écran 8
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

USAGE="Usage : $0 [--only <langue>] [--screen <écran>] [--force]"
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

SCREENS_ALL=(today drinks adapt challenges streak dashboard)
if [ -n "$SCREEN" ] && [[ ! " ${SCREENS_ALL[*]} " =~ " $SCREEN " ]]; then
  echo "Écran inconnu : $SCREEN (attendu : ${SCREENS_ALL[*]})" >&2; exit 2
fi
# Pillow sert à détecter l'îlot dynamique parasite : sans lui, on s'arrête.
python3 -c 'import PIL' 2>/dev/null || { echo "Pillow manquant (python3 -m pip install --user pillow)" >&2; exit 1; }

# Langue fastlane : langue de l'app, locale (src/marketing/strings.cjs, LOCALES).
LANGS=(
  "en-US en en_US oz" "fr-FR fr fr_FR cl" "de-DE de de_DE cl" "es-ES es es_ES cl" "it it it_IT cl"
  "ja ja ja_JP ml" "nl-NL nl nl_NL cl" "pt-BR pt pt_BR cl" "zh-Hans zh-Hans zh_CN ml"
)

# Langue demandée : à valider avant tout (build, simulateur).
if [ -n "$ONLY" ]; then
  KNOWN=0
  for entry in "${LANGS[@]}"; do [ "${entry%% *}" = "$ONLY" ] && KNOWN=1; done
  if [ "$KNOWN" = 0 ]; then
    echo "Langue inconnue : $ONLY (attendu : $(for e in "${LANGS[@]}"; do printf '%s ' "${e%% *}"; done))" >&2; exit 2
  fi
fi

# Heure affichée, la même pour toutes les langues, puis fenêtre de prise de vue.
CLOCK="11:20"
NOW_HM="$(date +%H:%M)"
MINUTES=$((10#${NOW_HM%:*} * 60 + 10#${NOW_HM#*:}))
if [ "$MINUTES" -lt 685 ] || [ "$MINUTES" -gt 1410 ]; then
  if [ "$FORCE" = 1 ]; then
    echo "WARN : il est $NOW_HM, hors de 11:25-23:30 (--force) : le journal et l'allure suivent l'heure réelle." >&2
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
COMMON=(-hasCompletedOnboarding YES -HBSync off -HBDrinksAt "$CLOCK" -HBWaveEnergy 0.4)

# Arguments par écran (choisis après essais, voir le rapport de la tâche).
screen_args() {
  case "$1" in
    # Anneau partiel, rangée des boissons.
    today)      echo "-HBDrinks shots -HBScreen today";;
    # Journal du jour, formulaire d'ajout ouvert : le choix de la boisson (pastilles
    # nommées), et chaque prise avec sa part d'eau (« +25 cl · compte 20 cl »).
    drinks)     echo "-HBDrinks shots -HBScreen log -HBLog form";;
    # Plaque Chaleur (31 °C : +25 cl) sur Aujourd'hui. Pastille de série masquée :
    # elle pousserait la plaque sous les touches et cacherait « Ajouter 25 cl ».
    adapt)      echo "-HBDrinks shots -HBScreen today -HBBonus heat -showStreak NO";;
    # Défi « sans soda » au jour 4 (trois jours validés), feuille de détail en grand.
    challenges) echo "-HBDrinks shots -HBScreen today -HBChallenge noSoda:4 -HBChallengeDetail large";;
    # Tableau de bord, un an de données (« year » règle le même objectif rond que « shots »).
    # La série calme : 14 jours réguliers, la règle (la moitié de l'objectif), la grâce, la pause.
    streak)     echo "-HBDrinks shots -HBScreen streak";;
    dashboard)  echo "-HBDrinks year -HBPage dashboard -HBDashboard period=year";;
  esac
}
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
MATCHED=0; FAILED=0
for entry in "${LANGS[@]}"; do
  read -r folder lang locale unit <<<"$entry"
  [ -n "$ONLY" ] && [ "$ONLY" != "$folder" ] && continue
  MATCHED=1
  mkdir -p "$OUT/$folder"
  for s in "${SCREENS[@]}"; do
    # shellcheck disable=SC2046
    xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" \
      -AppleLanguages "($lang)" -AppleLocale "$locale" -selectedUnit "$unit" \
      "${COMMON[@]}" $(screen_args "$s") >/dev/null
    sleep "$(settle "$s")"
    # L'îlot dynamique du simulateur s'affiche parfois par intermittence : on
    # reprend la capture (jusqu'à 5 fois) tant qu'un îlot noir est au centre du haut.
    island=1
    for try in 1 2 3 4 5; do
      status_bar
      xcrun simctl io "$UDID" screenshot "$OUT/$folder/$s.png" >/dev/null
      if python3 -c 'import sys; from PIL import Image; p=Image.open(sys.argv[1]).convert("RGB").getpixel((660,95)); sys.exit(1 if max(p)<14 else 0)' \
        "$OUT/$folder/$s.png"; then island=0; break; fi
      sleep 2
    done
    if [ "$island" = 1 ]; then echo "WARN : îlot dynamique encore présent : $folder/$s" >&2; FAILED=1; fi
    echo "$folder/$s"
  done
done
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
if [ "$MATCHED" = 0 ]; then echo "Langue inconnue : $ONLY" >&2; exit 2; fi
exit "$FAILED"
