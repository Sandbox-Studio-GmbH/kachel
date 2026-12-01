"""Erzeugt Shared/Localizable.xcstrings (de → en) aus tools/translations_en.json
und prüft, ob alle im Build gefundenen Schlüssel übersetzt sind."""
import json, glob, re, sys, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
tr = json.load(open(root / 'tools/translations_en.json'))
same = set()  # Schlüssel, die im Englischen gleich bleiben
strings = {}
for k, v in sorted(tr.items()):
    strings[k] = {"extractionState": "manual", "localizations": {"en": {"stringUnit": {"state": "translated", "value": v}}}}
cat = {"sourceLanguage": "de", "strings": strings, "version": "1.0"}
(root / 'Shared/Localizable.xcstrings').write_text(json.dumps(cat, ensure_ascii=False, indent=2))

# Prüfung gegen den letzten Build
keys = set()
for f in glob.glob(str(root / 'build/Build/Intermediates.noindex/**/*.stringsdata'), recursive=True):
    for arr in json.load(open(f)).get('tables', {}).values():
        keys.update(e['key'] for e in arr)
for f in list(root.glob('Shared/**/*.swift')) + list(root.glob('App/*.swift')) + list(root.glob('Widgets/*.swift')):
    for m in re.finditer(r'\b(?:L|Cap|capText)\(\s*"((?:[^"\\]|\\.)*)"', f.read_text()):
        if '\\(' not in m.group(1): keys.add(m.group(1))
untranslated = sorted(k for k in keys if k not in tr and re.search(r'[a-zäöüß]{2,}', k, re.I))
print(f"{len(tr)} Übersetzungen, {len(keys)} Schlüssel im Code")
print("Ohne Übersetzung (bleiben gleich):", untranslated)
