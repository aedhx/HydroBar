#!/bin/bash
# Captures App Store de l'iPhone, prises au simulateur avec les arguments de
# débogage du build Debug (voir docs/TESTFLIGHT_IOS.md, « Arguments de lancement
# de débogage »).
#
#   src/marketing/capture-ios.sh [--only <langue>] [--screen <écran>]
#
# Sortie : build/shots/ios/<langue fastlane>/<écran>.png (hors git).
# Écrans : today drinks adapt challenges dashboard.
# (L'écran 6 « gratuit » est composé depuis la capture `today`.)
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

ONLY=""; SCREEN=""
while [ $# -gt 0 ]; do
  case "$1" in
    --only) ONLY="$2"; shift 2;;
    --screen) SCREEN="$2"; shift 2;;
    *) echo "Usage : $0 [--only <langue>] [--screen <écran>]" >&2; exit 2;;
  esac
done

# Langue fastlane : langue de l'app, locale (src/marketing/strings.cjs, LOCALES).
LANGS=(
  "en-US en en_US" "fr-FR fr fr_FR" "de-DE de de_DE" "es-ES es es_ES" "it it it_IT"
  "ja ja ja_JP" "nl-NL nl nl_NL" "pt-BR pt pt_BR" "zh-Hans zh-Hans zh_CN"
)

# Arguments communs : accueil terminé, synchro à l'arrêt, journal de démonstration
# (boissons variées), eau agitée (vivante), style de cartes par défaut.
# -HBWaveEnergy 0.4 : vagues bien visibles sans déborder.
COMMON=(-hasCompletedOnboarding YES -HBSync off -HBDrinks demo -HBWaveEnergy 0.4)

# Arguments par écran (choisis après essais, voir le rapport de la tâche).
screen_args() {
  case "$1" in
    # Anneau partiel, rangée des boissons.
    today)      echo "-HBScreen today";;
    # Journal du jour (feuille « log ») avec les boissons de la démo.
    drinks)     echo "-HBScreen log";;
    # Plaque Chaleur (31 °C : +25 cl) sur Aujourd'hui.
    adapt)      echo "-HBScreen today -HBBonus heat";;
    # Défi « sans soda » au jour 4 (trois jours validés), feuille de détail ouverte.
    challenges) echo "-HBScreen today -HBChallenge noSoda:4 -HBChallengeDetail on";;
    # Tableau de bord, un an de données.
    dashboard)  echo "-HBPage dashboard -HBDrinks year -HBDashboard period=year";;
  esac
}
settle() { case "$1" in dashboard) echo 8;; *) echo 5;; esac; }

# 1. Simulateur dédié.
UDID="$(xcrun simctl list devices | grep -F "$SIM_NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)"
if [ -z "$UDID" ]; then
  RUNTIME="$(xcrun simctl list runtimes -j | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["runtimes"] if x["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS") and x["isAvailable"]]; print(sorted(r,key=lambda x:x["version"].split("."),reverse=False)[-1]["identifier"])')"
  UDID="$(xcrun simctl create "$SIM_NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max "$RUNTIME")"
  echo "Simulateur créé : $UDID"
fi
STATE="$(xcrun simctl list devices | grep -F "$UDID" | head -1)"
case "$STATE" in *Booted*) ;; *) xcrun simctl boot "$UDID";; esac
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --dataNetwork wifi --wifiMode active \
  --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
# Apparence claire/sombre : celle du simulateur, inchangée.

# 2. Build simulateur si absent.
if [ ! -d "$APP" ]; then
  xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-sim \
    CODE_SIGNING_ALLOWED=NO 2>&1 | tail -3
fi
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"

# 3. Autorisations : aucune alerte système ne doit apparaître.
for service in notifications health location photos; do
  xcrun simctl privacy "$UDID" grant "$service" "$BUNDLE" 2>/dev/null || true
done

# 4. Langue × écran.
SCREENS=(today drinks adapt challenges dashboard)
[ -n "$SCREEN" ] && SCREENS=("$SCREEN")
for entry in "${LANGS[@]}"; do
  read -r folder lang locale <<<"$entry"
  [ -n "$ONLY" ] && [ "$ONLY" != "$folder" ] && continue
  mkdir -p "$OUT/$folder"
  for s in "${SCREENS[@]}"; do
    # shellcheck disable=SC2046
    xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" \
      -AppleLanguages "($lang)" -AppleLocale "$locale" "${COMMON[@]}" $(screen_args "$s") >/dev/null
    sleep "$(settle "$s")"
    # L'îlot dynamique du simulateur s'affiche parfois par intermittence : on
    # reprend la capture (jusqu'à 5 fois) tant qu'un îlot noir est au centre du haut.
    for try in 1 2 3 4 5; do
      xcrun simctl io "$UDID" screenshot "$OUT/$folder/$s.png" >/dev/null 2>&1
      python3 -c 'import sys; from PIL import Image; p=Image.open(sys.argv[1]).convert("RGB").getpixel((660,95)); sys.exit(0 if max(p)<14 else 1)' \
        "$OUT/$folder/$s.png" || break
      sleep 2
    done
    echo "$folder/$s"
  done
done
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
