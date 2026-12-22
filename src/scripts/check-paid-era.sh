#!/usr/bin/env bash
# Refuse une archive App Store tant que la fin de l'ère payante n'est pas
# datée (SupportPack.paidEraEnd). Sans date, le pack Soutien serait offert à
# tous les nouveaux utilisateurs de la version gratuite, puis repris.
#
# Usage : src/scripts/check-paid-era.sh [SupportPack.swift]
#   APP_STILL_PAID=1  l'app soumise est encore payante : la date peut manquer.
set -euo pipefail

file="${1:-src/HydroBar/HydroBarCore/SupportPack.swift}"

if ! grep -qE 'static let paidEraEnd: Date\?[[:space:]]*=' "$file"; then
  echo "✗ paidEraEnd introuvable dans $file : la garde est à mettre à jour." >&2
  exit 1
fi
if ! grep -qE 'static let paidEraEnd: Date\?[[:space:]]*=[[:space:]]*nil' "$file"; then
  echo "✓ paidEraEnd est renseignée."
  exit 0
fi
if [[ "${APP_STILL_PAID:-0}" == "1" ]]; then
  echo "⚠ paidEraEnd vaut nil : permis, l'app est déclarée encore payante."
  exit 0
fi
cat >&2 <<'MSG'
✗ SupportPack.paidEraEnd vaut nil.
  Version gratuite : renseignez la date du passage au gratuit.
  App encore payante : relancez avec APP_STILL_PAID=1.
MSG
exit 1
