#!/usr/bin/env bash
# HydroBarCore est partagé entre l'app Mac et l'app iPhone : il ne doit
# dépendre d'aucun framework d'interface. Cette liste est la seule autorisée.
# Sans argument, vérifie aussi que les paysages embarqués sont à jour (node).
# Usage : check-core-imports.sh [dossier]   (défaut : src/HydroBar/HydroBarCore)
set -euo pipefail

dir="${1:-src/HydroBar/HydroBarCore}"
allowed='^(Foundation|Combine|UserNotifications|os)$'
# Santé, météo et position : seulement dans l'app iPhone (spec Santé § 7).
ios_only='^(HealthKit|WeatherKit|CoreLocation)$'
status=0

if [[ ! -d "$dir" ]]; then
  echo "check-core-imports.sh : dossier introuvable : $dir" >&2
  exit 2
fi

# grep renvoie 1 quand il ne trouve rien (succès) ; toute autre erreur est fatale.
matches=""
rc=0
matches="$(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*((public|internal|package|private|fileprivate)[[:space:]]+)?import[[:space:]]' "$dir" --include='*.swift')" || rc=$?
if [[ "$rc" -ne 0 && "$rc" -ne 1 ]]; then
  echo "check-core-imports.sh : échec de grep sur $dir (code $rc)" >&2
  exit 2
fi

if [[ -n "$matches" ]]; then
  while IFS= read -r match; do
    file="${match%%:*}"
    rest="${match#*:}"
    line="${rest%%:*}"
    module="$(sed -E 's/^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*((public|internal|package|private|fileprivate)[[:space:]]+)?import[[:space:]]+(class |struct |enum |func |protocol )?([A-Za-z_][A-Za-z0-9_]*).*/\5/' <<<"${rest#*:}")"
    if ! [[ "$module" =~ $allowed ]]; then
      if [[ "$module" =~ $ios_only ]]; then
        echo "$file:$line: import $module interdit dans HydroBarCore (réservé à HydroBariOS/)" >&2
      else
        echo "$file:$line: import $module interdit dans HydroBarCore" >&2
      fi
      status=1
    fi
  done <<<"$matches"
fi

# Appel sans argument : HealthKit, WeatherKit et CoreLocation n'apparaissent
# nulle part ailleurs que dans HydroBariOS/ (ni Shared, ni UI, ni Mac).
if [[ $# -eq 0 ]]; then
  ios_imports="$(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]+(HealthKit|WeatherKit|CoreLocation)([[:space:]]|$)' src/HydroBar --include='*.swift' || true)"
  while IFS= read -r match; do
    [[ -z "$match" || "$match" == src/HydroBar/HydroBariOS/* ]] && continue
    echo "${match%%:*}: HealthKit, WeatherKit et CoreLocation sont réservés à HydroBariOS/" >&2
    status=1
  done <<<"$ios_imports"

  # Les paysages embarqués viennent de leurs SVG, et d'eux seuls.
  scenes="src/marketing/scenes"
  if command -v node >/dev/null; then
    node --test "$scenes/convert.test.cjs" >/dev/null || { echo "Paysages : échec des tests, voir node --test $scenes/convert.test.cjs" >&2; status=1; }
    node "$scenes/convert.cjs" --check || status=1
  else
    echo "Paysages NON VÉRIFIÉS : node est absent, ni convert.test.cjs ni convert.cjs --check n'ont tourné."
  fi
fi

exit $status
