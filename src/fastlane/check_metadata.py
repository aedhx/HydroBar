#!/usr/bin/env python3
"""Vérifie les deux fiches App Store (Mac et iPhone) avant l'envoi.

`metadata/` est la fiche Mac, `metadata_ios/` celle de l'iPhone. App Store
Connect refuse une fiche dont un champ dépasse sa limite, mais ne le dit qu'au
moment de l'envoi, champ par champ. Ce script le dit tout de suite, pour toutes
les langues des deux dossiers.

Usage : python3 src/fastlane/check_metadata.py
"""

from __future__ import annotations

import pathlib
import re
import sys

HERE = pathlib.Path(__file__).parent
MAC, IOS = "metadata", "metadata_ios"
FOLDERS = [MAC, IOS]

# Limites d'App Store Connect, en caractères. La page de référence d'Apple compte les
# mots-clés en octets et en refuse les termes de deux lettres : les langues à
# alphabet latin suivent les deux règles. En japonais et en chinois, où un terme
# utile tient en deux signes, la liste va jusqu'à 100 caractères, les plus utiles
# d'abord (repli de 100 octets : docs/PUBLICATION_MAC_APP_STORE.md § 3).
LIMITS = {
    "name": 30,
    "subtitle": 30,
    "keywords": 100,
    "promotional_text": 170,
    "description": 4000,
    "release_notes": 4000,
}
REQUIRED = [*LIMITS, "support_url", "privacy_url"]
KEYWORD_BYTES = 100
KEYWORD_MIN = 3
CJK = ["ja", "zh-Hans"]
LOCALES = ["en-US", "fr-FR", "de-DE", "es-ES", "it", "ja", "nl-NL", "pt-BR", "zh-Hans"]

# Une seule fiche pour les deux plateformes : App Store Connect partage ces
# champs, et le second envoi écraserait le premier.
SHARED = ["name", "subtitle", "privacy_url"]
# Notes pour l'équipe de review, une par plateforme : 4000 octets au plus.
NOTES = "review_information"
NOTES_BYTES = 4000
# Règle 2.3.7 : pas de prix dans le nom, le sous-titre, les mots-clés ni le texte promotionnel.
PRICE = re.compile(r"\bfree\b|\bgratuit|\bgratis|\bgrátis|kostenlos|無料|免费|[€$£¥]|\d+[.,]\d\d", re.IGNORECASE)
PROSE = ["description", "promotional_text", "release_notes"]
# Le français met une espace fine insécable (U+202F) devant ces signes, sauf dans une heure ou une URL.
FRENCH_SPACE = re.compile(r"(?<!\u202f)[;?!%»]|(?<![\u202f\d]):(?!//)|«(?!\u202f)")


def read(folder: str, locale: str, field: str) -> str | None:
    path = HERE / folder / locale / f"{field}.txt"
    return path.read_text(encoding="utf-8").strip() if path.exists() else None


def check_locale(folder: str, locale: str) -> list[str]:
    errors = []
    fields = {field: read(folder, locale, field) or "" for field in REQUIRED}
    where = f"{folder}/{locale}"

    for field, value in fields.items():
        if not value:
            errors.append(f"{where}/{field} : manquant")
        elif len(value) > LIMITS.get(field, len(value)):
            errors.append(f"{where}/{field} : {len(value)} caractères, limite {LIMITS[field]}")

    words = [word.strip().lower() for word in fields["keywords"].split(",")]
    if any(not word for word in words):
        errors.append(f"{where}/keywords : mot-clé vide (virgule en trop)")
    if locale not in CJK:
        if (size := len(fields["keywords"].encode())) > KEYWORD_BYTES:
            errors.append(f"{where}/keywords : {size} octets, limite {KEYWORD_BYTES}")
        for word in words:
            if 0 < len(word) < KEYWORD_MIN:
                errors.append(f"{where}/keywords : « {word} » a moins de {KEYWORD_MIN} lettres")
    if len(set(words)) != len(words):
        errors.append(f"{where}/keywords : mot-clé en double")
    # Le nom et le sous-titre sont déjà indexés : y répéter un mot dans les
    # mots-clés gâche de la place. Une expression de plusieurs mots aussi :
    # l'App Store combine lui-même les mots séparés par des virgules.
    indexed = f"{fields['name']} {fields['subtitle']}".lower()
    indexed_words = set(re.findall(r"\w+", indexed))
    for word in words:
        if " " in word:
            errors.append(f"{where}/keywords : « {word} » en plusieurs mots, à séparer par des virgules")
        elif word in indexed_words or (locale in CJK and len(word) > 1 and word in indexed):
            errors.append(f"{where}/keywords : « {word} » est déjà dans le nom ou le sous-titre")

    for field in ("name", "subtitle", "keywords", "promotional_text"):
        if match := PRICE.search(fields[field]):
            errors.append(f"{where}/{field} : « {match[0]} » parle de prix (règle 2.3.7)")

    for field in PROSE:
        if "<" in fields[field]:
            errors.append(f"{where}/{field} : pas de HTML")
        if "—" in fields[field]:
            errors.append(f"{where}/{field} : pas de tiret long")
        if locale == "fr-FR":
            if match := FRENCH_SPACE.search(fields[field]):
                excerpt = fields[field][max(match.start() - 15, 0):match.end() + 5]
                errors.append(f"{where}/{field} : espace fine (U+202F) manquante dans « {excerpt} »")
            if "’" in fields[field]:
                errors.append(f"{where}/{field} : apostrophe courbe")
    return errors


def check_notes(folder: str) -> list[str]:
    where = f"{folder}/{NOTES}"
    notes = read(folder, NOTES, "notes")
    if not notes:
        return [f"{where}/notes : manquant"]
    errors = []
    if (size := len(notes.encode())) > NOTES_BYTES:
        errors.append(f"{where}/notes : {size} octets, limite {NOTES_BYTES}")
    # Nom, e-mail et téléphone se saisissent dans App Store Connect, jamais ici.
    if "@" in notes:
        errors.append(f"{where}/notes : adresse e-mail")
    for path in sorted((HERE / folder / NOTES).iterdir()):
        if path.name != "notes.txt":
            errors.append(f"{where}/{path.name} : seules les notes vont dans le dépôt")
    return errors


def check() -> list[str]:
    errors = [error for folder in FOLDERS for locale in LOCALES for error in check_locale(folder, locale)]
    errors += [error for folder in FOLDERS for error in check_notes(folder)]
    for locale in LOCALES:
        for field in SHARED:
            if read(MAC, locale, field) != read(IOS, locale, field):
                errors.append(f"{locale}/{field} : différent entre {MAC} et {IOS}, alors que l'App Store le partage")
    return errors


if __name__ == "__main__":
    problems = check()
    for problem in problems:
        print(f"✗ {problem}")
    if problems:
        sys.exit(1)
    print(f"✓ Fiches App Store Mac et iPhone valides pour {len(LOCALES)} langues")
