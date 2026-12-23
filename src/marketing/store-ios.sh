#!/bin/bash
# Les images iPhone de la fiche App Store, d'un bout à l'autre : captures au
# simulateur « HydroBar Shots », puis rendu, contrôles et planches contact.
#
#   src/marketing/store-ios.sh [--only <langue>[,<langue>…]] [--force]
#
# Sans --force (entre 11 h 25 et 23 h 30) : src/fastlane/screenshots_ios/<langue>/.
# Avec --force : images de travail, dans build/verif/fiche/<langue>/.
# Planches contact dans les deux cas : build/verif/fiche/iphone-<langue>.png.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
RENDER=(--ios)
CAPTURE=()
while [ $# -gt 0 ]; do
  case "$1" in
    --only)
      if [ $# -lt 2 ]; then echo "--only attend une valeur" >&2; exit 2; fi
      CAPTURE+=(--only "$2"); RENDER+=(--only "$2"); shift 2;;
    --force) CAPTURE+=(--force); RENDER+=(--draft); shift;;
    *) echo "Usage : $0 [--only <langue>[,<langue>…]] [--force]" >&2; exit 2;;
  esac
done
"$HERE/capture-ios.sh" ${CAPTURE[@]+"${CAPTURE[@]}"}
node "$HERE/render.cjs" "${RENDER[@]}"
