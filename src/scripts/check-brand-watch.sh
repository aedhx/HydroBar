#!/bin/bash
# HydroBarBrand doit compiler pour la montre, avec HydroBarCore : sans cible ni
# projet, on vérifie seulement les types, avec le SDK de watchOS.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)/HydroBar"
sdk="$(xcrun --sdk watchos --show-sdk-path 2>/dev/null)" || { echo "SDK watchOS absent : vérification sautée"; exit 0; }
version="$(grep -m1 'SWIFT_VERSION' "$root/HydroBar.xcodeproj/project.pbxproj" | tr -dc '0-9.')"
xcrun --sdk watchos swiftc -typecheck -sdk "$sdk" -target arm64_32-apple-watchos11.0 -swift-version "${version%%.*}" \
    -D DEBUG -module-name HydroBarWatchCheck "$root"/HydroBarCore/*.swift "$root"/HydroBarBrand/*.swift
echo "✓ HydroBarBrand compile pour watchOS"
