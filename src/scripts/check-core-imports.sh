#!/usr/bin/env bash
# HydroBarCore est partagé entre l'app Mac et l'app iPhone : il ne doit
# dépendre d'aucun framework d'interface. Cette liste est la seule autorisée.
# Usage : check-core-imports.sh [dossier]   (défaut : src/HydroBar/HydroBarCore)
set -euo pipefail

dir="${1:-src/HydroBar/HydroBarCore}"
allowed='^(Foundation|Combine|UserNotifications|os)$'
status=0

while IFS= read -r match; do
  file="${match%%:*}"
  rest="${match#*:}"
  line="${rest%%:*}"
  module="$(sed -E 's/^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]+(class |struct |enum |func |protocol )?([A-Za-z_][A-Za-z0-9_]*).*/\3/' <<<"${rest#*:}")"
  if ! [[ "$module" =~ $allowed ]]; then
    echo "$file:$line: import $module interdit dans HydroBarCore" >&2
    status=1
  fi
done < <(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]' "$dir" --include='*.swift' || true)

exit $status
