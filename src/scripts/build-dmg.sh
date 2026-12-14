#!/bin/bash
# src/scripts/build-dmg.sh — builds HydroBar.app in Release and packages it as a DMG + ZIP.
#
# Usage:
#   ./src/scripts/build-dmg.sh
#
# Distribution signée (recommandé — supprime l'écran « app endommagée ») :
#   DEVELOPMENT_TEAM=XXXXXXXXXX \
#   SIGNING_IDENTITY="Developer ID Application: Ton Nom (XXXXXXXXXX)" \
#   DEVELOPER_ID_PROFILE=~/Downloads/HydroBar_Developer_ID.provisionprofile \
#   NOTARY_PROFILE=HydroBarNotary \
#   ./src/scripts/build-dmg.sh
#
# Préparer NOTARY_PROFILE une seule fois (le mot de passe reste dans le keychain) :
#   xcrun notarytool store-credentials HydroBarNotary \
#     --apple-id "toi@exemple.com" \
#     --team-id XXXXXXXXXX \
#     --password "mot-de-passe-pour-application"
#
# Sans SIGNING_IDENTITY, le script retombe sur une signature ad-hoc et le dit
# clairement : utilisable pour tester localement, PAS pour distribuer.
#
# Avec SIGNING_IDENTITY, DEVELOPER_ID_PROFILE est obligatoire : la synchro
# iCloud exige un profil de provisionnement Developer ID intégré à l'app
# (developer.apple.com › Profiles › Developer ID, App ID com.adxcool.HydroBar
# avec iCloud). Sans signature, l'app est construite avec
# CODE_SIGNING_ALLOWED=NO : HBCloudKitEnabled vaut NO et la synchro reste coupée.
#
# Pour une release, le chemin habituel ne passe pas par ces variables : la CI
# construit l'app (workflow Release, Xcode 26), puis ./src/scripts/notarize-release.sh la
# signe et la notarise avec le compte connecté dans Xcode, sans certificat à
# installer.

set -euo pipefail

# Les chemins ci-dessous partent de la racine du dépôt, où que le script soit lancé.
cd "$(dirname "$0")/../.."

SCHEME="HydroBar"
PROJECT="src/HydroBar/HydroBar.xcodeproj"
BUILD_DIR="/tmp/HydroBar-build"

# Paramètres de signature, tous optionnels — voir l'en-tête.
DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}"
SIGNING_IDENTITY="${SIGNING_IDENTITY:-}"
NOTARY_PROFILE="${NOTARY_PROFILE:-}"
DEVELOPER_ID_PROFILE="${DEVELOPER_ID_PROFILE:-}"
ENTITLEMENTS_TEMPLATE="src/scripts/dmg/HydroBar-DeveloperID.entitlements"

# Vérifié avant le build : un oubli doit coûter une seconde, pas dix minutes.
if [ -n "$SIGNING_IDENTITY" ]; then
  if [ -z "$DEVELOPER_ID_PROFILE" ] || [ ! -f "$DEVELOPER_ID_PROFILE" ]; then
    echo "✗ SIGNING_IDENTITY est défini mais DEVELOPER_ID_PROFILE ne désigne aucun fichier."
    echo "  La synchro iCloud exige un profil Developer ID (voir l'en-tête du script)."
    exit 1
  fi
  if [ ! -f "$ENTITLEMENTS_TEMPLATE" ]; then
    echo "✗ $ENTITLEMENTS_TEMPLATE introuvable."
    exit 1
  fi
fi

# La version vient du projet : la coder en dur ici garantissait un DMG mal nommé
# tôt ou tard (cf. docs/AUDIT_TECHNIQUE.md § P3-7).
VERSION=$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -showBuildSettings 2>/dev/null \
          | awk -F' = ' '/[[:space:]]MARKETING_VERSION = /{print $2; exit}')
if [ -z "$VERSION" ]; then
  echo "✗ Impossible de lire MARKETING_VERSION depuis $PROJECT"
  exit 1
fi
DMG_NAME="HydroBar-v${VERSION}.dmg"
ZIP_NAME="HydroBar-v${VERSION}.zip"
echo "→ Version $VERSION (lue depuis le projet)"

echo "→ Cleaning previous build..."
rm -rf "$BUILD_DIR" "$DMG_NAME" "$ZIP_NAME"

# Sans identité Developer ID, le build ne signe rien : l'app est signée ad-hoc
# plus bas de toute façon, et la signature automatique du projet exigerait un
# certificat de développement et un profil que ni la CI ni un Mac non
# enregistré sur le compte développeur ne possèdent.
SIGNING_ARGS=()
if [ -z "$SIGNING_IDENTITY" ]; then
  SIGNING_ARGS=(CODE_SIGNING_ALLOWED=NO)
fi

echo "→ Building HydroBar (Release)..."
# Pas de `| grep … || true` ici : ça masquait le code de sortie de xcodebuild et
# un build en échec passait inaperçu. La sortie va dans un fichier, et seules les
# lignes utiles sont affichées.
BUILD_LOG="$BUILD_DIR.log"
set +e
xcodebuild build \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$BUILD_DIR" \
  ${DEVELOPMENT_TEAM:+DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM"} \
  ${SIGNING_ARGS[@]+"${SIGNING_ARGS[@]}"} \
  > "$BUILD_LOG" 2>&1
BUILD_STATUS=$?
set -e
grep -E "error:|warning:" "$BUILD_LOG" || true
if [ "$BUILD_STATUS" -ne 0 ]; then
  echo "✗ Build failed (code $BUILD_STATUS) — journal complet : $BUILD_LOG"
  exit 1
fi

APP_PATH=$(find "$BUILD_DIR" -name "HydroBar.app" -not -path "*/Index*" | head -1)
if [ -z "$APP_PATH" ]; then
  echo "✗ HydroBar.app not found — journal complet : $BUILD_LOG"
  exit 1
fi
echo "→ App built: $APP_PATH"

# Le README promet Apple Silicon et Intel : sans destination générique, xcodebuild
# ne compilait que l'architecture de la machine (la v1.2 est sortie en arm64 seul).
ARCHS=$(lipo -archs "$APP_PATH/Contents/MacOS/HydroBar")
case "$ARCHS" in
  *arm64*x86_64*|*x86_64*arm64*) echo "→ Universal binary: $ARCHS" ;;
  *) echo "✗ Binaire non universel ($ARCHS)"; exit 1 ;;
esac

# ── Signature ────────────────────────────────────────────────────────────────
# Le profil embarqué par le build est un profil de développement : on le
# retire dans les deux cas. En Developer ID, le profil Developer ID le
# remplace (il porte iCloud).
find "$APP_PATH" -name "embedded.provisionprofile" -delete

if [ -n "$SIGNING_IDENTITY" ]; then
  echo "→ Signing with Developer ID..."
  cp "$DEVELOPER_ID_PROFILE" "$APP_PATH/Contents/embedded.provisionprofile"
  # Entitlements de l'app : le modèle du dépôt, plus l'identifiant d'app et
  # l'équipe lus dans le profil. Ces deux valeurs ne sont jamais affichées.
  ENTITLEMENTS="$BUILD_DIR/HydroBar-DeveloperID.entitlements"
  PROFILE_PLIST="$BUILD_DIR/profile.plist"
  cp "$ENTITLEMENTS_TEMPLATE" "$ENTITLEMENTS"
  security cms -D -i "$DEVELOPER_ID_PROFILE" > "$PROFILE_PLIST"
  APP_IDENTIFIER=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$PROFILE_PLIST")
  TEAM_IDENTIFIER=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.team-identifier' "$PROFILE_PLIST")
  rm -f "$PROFILE_PLIST"
  case "$APP_IDENTIFIER" in
    *.com.adxcool.HydroBar) ;;
    *) echo "✗ Le profil Developer ID n'est pas celui de com.adxcool.HydroBar."; exit 1 ;;
  esac
  /usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APP_IDENTIFIER" "$ENTITLEMENTS" >/dev/null
  /usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM_IDENTIFIER" "$ENTITLEMENTS" >/dev/null
  unset APP_IDENTIFIER TEAM_IDENTIFIER
  # De l'intérieur vers l'extérieur : signer l'app avant ses extensions
  # invaliderait la signature de l'app.
  # --options runtime (hardened runtime) et --timestamp sont tous deux exigés
  # par la notarisation.
  while IFS= read -r ext; do
    [ -n "$ext" ] || continue
    echo "   · $(basename "$ext")"
    codesign --force --options runtime --timestamp \
      --sign "$SIGNING_IDENTITY" "$ext"
  done < <(find "$APP_PATH/Contents/PlugIns" -name "*.appex" 2>/dev/null)

  codesign --force --options runtime --timestamp \
    --entitlements "$ENTITLEMENTS" \
    --sign "$SIGNING_IDENTITY" "$APP_PATH"

  echo "→ Verifying signature..."
  codesign --verify --deep --strict --verbose=2 "$APP_PATH"
  # Dans une variable d'abord : avec `pipefail`, un `grep -q` qui s'arrête au
  # premier résultat peut couper codesign et faire échouer une app en règle.
  signed_entitlements=$(codesign -d --entitlements - --xml "$APP_PATH" 2>/dev/null || true)
  if ! grep -q "iCloud.com.adxcool.HydroBar" <<<"$signed_entitlements"; then
    echo "✗ L'app signée ne porte pas le conteneur iCloud."
    exit 1
  fi
  SIGNED=1
else
  echo "⚠  SIGNING_IDENTITY absent — signature ad-hoc."
  echo "   L'app affichera « HydroBar est endommagé » chez les utilisateurs."
  echo "   Utilisable pour tester localement, pas pour distribuer."
  while IFS= read -r ext; do
    [ -n "$ext" ] || continue
    codesign --force --sign "-" "$ext"
  done < <(find "$APP_PATH/Contents/PlugIns" -name "*.appex" 2>/dev/null)
  codesign --force --sign "-" "$APP_PATH"
  SIGNED=0
fi

# ── Packaging ────────────────────────────────────────────────────────────────
echo "→ Creating DMG..."
./src/scripts/package-dmg.sh "$APP_PATH" "$DMG_NAME"

echo "→ Creating ZIP..."
ditto -c -k --keepParent "$APP_PATH" "$ZIP_NAME"

# ── Notarisation ─────────────────────────────────────────────────────────────
# Le ticket est agrafé au DMG, pas au ZIP : `stapler` ne sait pas agrafer une
# archive. Un ZIP notarisé fonctionne quand même — Gatekeeper interroge Apple
# en ligne au premier lancement — mais le DMG agrafé marche hors connexion.
if [ "$SIGNED" -eq 1 ] && [ -n "$NOTARY_PROFILE" ]; then
  echo "→ Notarizing $DMG_NAME (peut prendre quelques minutes)..."
  xcrun notarytool submit "$DMG_NAME" \
    --keychain-profile "$NOTARY_PROFILE" \
    --wait

  echo "→ Stapling ticket..."
  xcrun stapler staple "$DMG_NAME"

  echo "→ Gatekeeper check..."
  spctl -a -vvv -t install "$DMG_NAME" || true
elif [ "$SIGNED" -eq 1 ]; then
  echo "⚠  NOTARY_PROFILE absent — DMG signé mais NON notarisé."
  echo "   Gatekeeper le bloquera quand même. Voir l'en-tête du script."
fi

echo ""
echo "✓ Done:"
echo "  $(pwd)/$DMG_NAME"
echo "  $(pwd)/$ZIP_NAME"
if [ "$SIGNED" -eq 1 ] && [ -n "$NOTARY_PROFILE" ]; then
  echo "  signé + notarisé — prêt à distribuer"
elif [ "$SIGNED" -eq 1 ]; then
  echo "  signé, non notarisé"
else
  echo "  ad-hoc — test local uniquement"
fi
