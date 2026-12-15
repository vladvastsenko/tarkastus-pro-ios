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
