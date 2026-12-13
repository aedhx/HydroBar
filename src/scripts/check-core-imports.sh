#!/usr/bin/env bash
# HydroBarCore est partagé entre l'app Mac et l'app iPhone : il ne doit
# dépendre d'aucun framework d'interface. Cette liste est la seule autorisée.
# Usage : check-core-imports.sh [dossier]   (défaut : src/HydroBar/HydroBarCore)
set -euo pipefail

dir="${1:-src/HydroBar/HydroBarCore}"
allowed='^(Foundation|Combine|UserNotifications|os)$'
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
      echo "$file:$line: import $module interdit dans HydroBarCore" >&2
      status=1
    fi
  done <<<"$matches"
fi

exit $status
