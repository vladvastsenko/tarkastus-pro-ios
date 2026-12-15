import json
from pathlib import Path
languages = set("en fi sv nb da et lv lt ru de fr es it pl nl pt cs sk hu ro bg hr sl el uk".split())
for kind in ("fire", "moisture"):
    data = json.loads(Path(f"TarkastusPro/Resources/pro-{kind}.json").read_text())["locales"]
    assert set(data) == languages, kind
    keys = set(data["en"])
    for locale, values in data.items():
        assert set(values) == keys and all(v.strip() for v in values.values()), (kind, locale)
    print(kind, len(keys), "keys in", len(data), "languages")

import re
root = Path("TarkastusPro")
locales = {p.parent.stem: p for p in root.glob("*.lproj/Localizable.strings")}
assert set(locales) == languages
pattern = re.compile(r'^("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*");$', re.M)
base = None
for locale, path in sorted(locales.items()):
    pairs = [(json.loads(k), json.loads(v)) for k, v in pattern.findall(path.read_text())]
    keys = set(k for k, v in pairs)
    assert len(keys) == len(pairs) and all(v.strip() for k,v in pairs), locale
    if base is None: base = keys
    assert keys == base, locale
print("Common UI/PDF dictionary:", len(base), "keys in", len(locales), "languages")
