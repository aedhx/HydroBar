#!/usr/bin/env python3
"""Ajoute des clés traduites à un String Catalog.

Usage : python3 -I src/scripts/add-strings.py <catalogue.xcstrings> < entrees.json

Entrée : une liste d'objets
  {"key": "...", "comment": "...", "de": "...", "es": "...", "fr": "...",
   "it": "...", "ja": "...", "nl": "...", "pt": "...", "zh-Hans": "..."}
Une clé déjà présente garde ses traductions existantes et reçoit celles qui
manquent. Le fichier est réécrit au format d'Xcode.
"""
import json
import re
import sys

LANGS = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]

path = sys.argv[1]
entries = json.load(sys.stdin)
with open(path, encoding="utf-8") as f:
    catalog = json.load(f)

for entry in entries:
    missing = [lang for lang in LANGS if not entry.get(lang)]
    if missing:
        sys.exit(f"✗ {entry['key']!r} : traductions manquantes {missing}")
    item = catalog["strings"].setdefault(entry["key"], {})
    item.setdefault("comment", entry["comment"])
    item.setdefault("extractionState", "manual")
    localizations = item.setdefault("localizations", {})
    for lang in LANGS:
        localizations.setdefault(lang, {"stringUnit": {"state": "translated", "value": entry[lang]}})

with open(path, "w", encoding="utf-8") as f:
    # Comme Xcode : pas de saut de ligne final.
    text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
    # Xcode écrit un objet vide sur trois lignes (avec une ligne vide).
    text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
    f.write(text)
print(f"✓ {len(entries)} clé(s) dans {path}")
