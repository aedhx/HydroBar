#!/usr/bin/env python3
"""Ajoute des clés traduites à un String Catalog.

Usage : python3 -I src/scripts/add-strings.py <catalogue.xcstrings> < entrees.json

Entrée : une liste d'objets
  {"key": "...", "comment": "...", "de": "...", "es": "...", "fr": "...",
   "it": "...", "ja": "...", "nl": "...", "pt": "...", "zh-Hans": "..."}
Une entrée peut porter "plurals" (variations de pluriel xcstrings) à la
place des traductions simples. Une clé déjà présente garde ses traductions existantes et reçoit celles qui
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
    # Entrée à pluriel : "plurals": {"en": {"one": "...", "other": "..."}, ...}
    # à la place des traductions simples (en compris, langue source).
    if "plurals" in entry:
        item = catalog["strings"].setdefault(entry["key"], {})
        item.setdefault("comment", entry["comment"])
        item.setdefault("extractionState", "manual")
        localizations = item.setdefault("localizations", {})
        for lang in ["en"] + LANGS:
            forms = entry["plurals"].get(lang)
            if not forms or "other" not in forms:
                sys.exit(f"✗ {entry['key']!r} : pluriel manquant pour {lang}")
            localizations.setdefault(lang, {"variations": {"plural": {
                form: {"stringUnit": {"state": "translated", "value": value}} for form, value in forms.items()}}})
        continue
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
