#!/usr/bin/env python3
"""Bouwt Shared/Localizable.xcstrings en Splitr/InfoPlist.xcstrings (en, nl, fr)
en controleert dat elke tekst uit de code een vertaling heeft."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract_strings import keys  # noqa: E402
from translations import INFOPLIST, PLURALS, T  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def plural(one, other, with_many=False):
    forms = {"one": unit(one), "other": unit(other)}
    if with_many:
        forms["many"] = unit(other)
    return {"variations": {"plural": forms}}


def write(path, strings):
    data = {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2, separators=(",", " : "))
        f.write("\n")


def main():
    found = {k: v for k, v in keys().items() if "String(format" not in k}
    missing = [k for k in found if k not in T and k not in PLURALS]
    if missing:
        print("Ontbrekende vertalingen:")
        for k in missing:
            print(f"  {k!r}  ({found[k]})")
        sys.exit(1)
    unused = [k for k in list(T) + list(PLURALS) if k not in found]
    if unused:
        print("Let op, niet (meer) gebruikt:", unused)

    strings = {}
    for key, (nl, fr) in T.items():
        strings[key] = {"localizations": {"en": unit(key), "nl": unit(nl), "fr": unit(fr)}}
    for key, forms in PLURALS.items():
        strings[key] = {"localizations": {
            "en": plural(*forms["en"]), "nl": plural(*forms["nl"]), "fr": plural(*forms["fr"], with_many=True)}}
    write(os.path.join(ROOT, "Shared", "Localizable.xcstrings"), strings)

    info = {}
    for key, (en, nl, fr) in INFOPLIST.items():
        info[key] = {"localizations": {"en": unit(en), "nl": unit(nl), "fr": unit(fr)},
                     "shouldTranslate": key not in ("CFBundleDisplayName", "CFBundleName")}
    write(os.path.join(ROOT, "Splitr", "InfoPlist.xcstrings"), info)
    print(f"{len(strings)} teksten in en/nl/fr geschreven")


if __name__ == "__main__":
    main()
