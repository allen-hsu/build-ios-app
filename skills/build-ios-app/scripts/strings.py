"""bash scripts/ios.sh strings [language …] [translations.json]

After a build: puts the texts that the compiler found into App/Localizable.xcstrings, removes the ones that are gone,
and lists what has no translation. The languages are those of the catalogue and those you name: bash scripts/ios.sh strings zh-Hant ja
A file ending in .json fills in translations: one object, {"English text": {"ja": "…", "zh-Hant": "…"}}.
"""
import json, pathlib, re, subprocess, sys

app, build, *more = sys.argv[1:]
files, named = [x for x in more if x.endswith(".json")], [x for x in more if not x.endswith(".json")]
path = pathlib.Path("App/Localizable.xcstrings")
if not path.exists(): path.write_text('{"sourceLanguage": "en", "strings": {}, "version": "1.0"}')
found = [str(f) for f in pathlib.Path(build).rglob("*.stringsdata") if f"{app}.build" in f.parts and "Release" not in str(f)]
if not found: sys.exit("Nothing built yet: bash scripts/ios.sh build")
subprocess.run(["xcrun", "xcstringstool", "sync", str(path), *[x for f in found for x in ("--stringsdata", f)]], check=True)

c = json.loads(path.read_text("utf8")); strings = c["strings"]
gone = [k for k, s in strings.items() if s.get("extractionState") == "stale"]
for k in gone: del strings[k]

holes = lambda s: sorted(re.sub(r"\d+\$", "", x) for x in re.findall(r"%(?:\d+\$)?(?:@|l*[dfu]|\.\d+f)", s))
wrong = []
for f in files:
    for k, by in json.loads(pathlib.Path(f).read_text("utf8")).items():
        if k not in strings: wrong.append(f"not in the last build: {k!r}"); continue
        for l, v in by.items():
            if holes(v) != holes(k): wrong.append(f"{l}, other placeholders: {k!r}"); continue
            strings[k].setdefault("localizations", {})[l] = {"stringUnit": {"state": "translated", "value": v}}
path.write_text(json.dumps(c, ensure_ascii=False, indent=2, separators=(",", " : ")) + "\n", "utf8")

languages = sorted(set(named) | {l for s in strings.values() for l in s.get("localizations", {})} - {"en"})
print(f"{len(strings)} texts, {len(gone)} gone, languages: en {' '.join(languages)}")
missing = {k: [l for l in languages if l not in s.get("localizations", {})] for k, s in strings.items() if s.get("shouldTranslate") is not False and re.search(r"[^\W\d_]", re.sub(r"%(\d+\$)?(l*[dfu]|@)", "", k))}
missing = {k: v for k, v in missing.items() if v}
for k, v in missing.items(): print("missing", " ".join(v), json.dumps(k, ensure_ascii=False))
for w in wrong: print("WRONG", w)
sys.exit(1 if missing or wrong else 0)
