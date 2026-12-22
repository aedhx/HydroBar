#!/usr/bin/env python3
"""Pose les espaces fines insécables dans les valeurs françaises d'un catalogue.

Usage : python3 -I src/scripts/fix-french-spacing.py <catalogue.xcstrings>...
Idempotent. Ne remplace qu'une espace ordinaire déjà présente, donc ni une
heure ni une adresse, et jamais celle qui précède un format (« %@ », « %lld »).
"""
import json
import re
import sys

THIN = "\u202f"
BEFORE = re.compile(r"(?<=\S) (?=[;:?!»]|%%|%(?=$|[\s.,;:!?)»]))")
OPENING = re.compile(r"« ")


def fix(text):
    return OPENING.sub("«" + THIN, BEFORE.sub(THIN, text))


def walk(node):
    count = 0
    for key, item in node.items():
        if key == "value" and isinstance(item, str):
            fixed = fix(item)
            count += fixed != item
            node[key] = fixed
        elif isinstance(item, dict):
            count += walk(item)
    return count


for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as f:
        catalog = json.load(f)
    changed = sum(walk(e["localizations"]["fr"]) for e in catalog["strings"].values() if "fr" in e.get("localizations", {}))
    if changed:
        text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
        # Xcode écrit un objet vide sur trois lignes (avec une ligne vide).
        text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
    print(f"✓ {changed} valeur(s) dans {path}")
