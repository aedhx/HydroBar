#!/usr/bin/env bash
# Refuse une archive App Store tant que la fin de l'ère payante n'est pas
# datée (SupportPack.paidEraEnd). Sans date, le pack Soutien serait offert à
# tous les nouveaux utilisateurs de la version gratuite, puis repris.
#
# Usage : src/scripts/check-paid-era.sh [SupportPack.swift]
#   APP_STILL_PAID=1  l'app soumise est encore payante : la date peut manquer.
set -euo pipefail

file="${1:-src/HydroBar/HydroBarCore/SupportPack.swift}"
declaration='^[[:space:]]*static let paidEraEnd: Date\?[[:space:]]*='

if ! grep -qE "$declaration" "$file"; then
  echo "✗ paidEraEnd introuvable dans $file : la garde est à mettre à jour." >&2
  exit 1
fi
# Une vraie date, sur la même ligne : ni nil, ni .none, ni Date() (l'heure du lancement).
if grep -qE "$declaration"'[[:space:]]*Date\([^)]' "$file"; then
  echo "✓ paidEraEnd est renseignée."
  exit 0
fi
if [[ "${APP_STILL_PAID:-0}" == "1" ]]; then
  echo "⚠ paidEraEnd n'a pas de date : permis, l'app est déclarée encore payante."
  exit 0
fi
cat >&2 <<'MSG'
✗ SupportPack.paidEraEnd n'a pas de date.
  Version gratuite : renseignez la date du passage au gratuit, sur la même
  ligne : = Date(timeIntervalSince1970: …)
  App encore payante : relancez avec APP_STILL_PAID=1.
MSG
exit 1
