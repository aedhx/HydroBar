#!/usr/bin/env bash
# HydroBarCore doit compiler seul, sans le reste de l'app, pour macOS, iOS et
# watchOS : c'est ce qui le rend partageable avec l'iPhone et la montre.
# Usage : check-core-standalone.sh [dossier]   (défaut : src/HydroBar/HydroBarCore)
set -euo pipefail

dir="${1:-src/HydroBar/HydroBarCore}"
pbxproj="src/HydroBar/HydroBar.xcodeproj/project.pbxproj"

if [[ ! -d "$dir" ]]; then
  echo "check-core-standalone.sh : dossier introuvable : $dir" >&2
  exit 2
fi

mac_target="$(grep -m1 -oE 'MACOSX_DEPLOYMENT_TARGET = [0-9.]+' "$pbxproj" | awk '{print $3}')"
if [[ -z "$mac_target" ]]; then
  echo "check-core-standalone.sh : cible macOS introuvable dans $pbxproj" >&2
  exit 2
fi

files=()
while IFS= read -r f; do files+=("$f"); done < <(find "$dir" -name '*.swift' | sort)

echo "Core seul — macOS $mac_target (${#files[@]} fichiers)"
xcrun --sdk macosx swiftc -typecheck -swift-version 5 \
  -target "arm64-apple-macos$mac_target" "${files[@]}"

echo "Core seul — iOS 18.0 simulateur"
xcrun --sdk iphonesimulator swiftc -typecheck -swift-version 5 \
  -target arm64-apple-ios18.0-simulator "${files[@]}"

# Les montres d'avant la Series 9 : `Int` et `CGFloat` y font 32 bits. Le
# simulateur, en 64 bits, ne le montre pas.
echo "Core seul — watchOS 11.0, 32 bits"
xcrun --sdk watchos swiftc -typecheck -swift-version 5 \
  -target arm64_32-apple-watchos11.0 "${files[@]}"
