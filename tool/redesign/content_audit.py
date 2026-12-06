#!/usr/bin/env python3
"""Content-preservation audit for the v0.2.8 -> redesign port.

Compares every file under assets/ at the v0.2.8 foundation commit (a8fb4e3)
with the working tree:
  * every file must still exist,
  * byte-identical, or (for JSON) a superset of the old content,
and prints before/after counts (surahs, ayahs, Urdu lines, duas, ziyarat ...).

Usage: python3 tool/redesign/content_audit.py [BASE_REF] [--json out.json]
Exit code 1 if anything was lost.
"""
import collections
import hashlib
import json
import os
import subprocess
import sys

BASE = "a8fb4e3"
args = [a for a in sys.argv[1:]]
out_json = None
if "--json" in args:
    i = args.index("--json")
    out_json = args[i + 1]
    del args[i : i + 2]
if args:
    BASE = args[0]

ROOT = subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()
os.chdir(ROOT)


def git_files(ref, prefix="assets"):
    out = subprocess.check_output(["git", "ls-tree", "-r", "--name-only", ref, prefix], text=True)
    return [l for l in out.splitlines() if l]


def git_blob(ref, path):
    return subprocess.check_output(["git", "show", f"{ref}:{path}"])


def is_superset(old, new):
    """True if `new` contains everything in `old` (dict keys/values, list items)."""
    if isinstance(old, dict):
        if not isinstance(new, dict):
            return False
        return all(k in new and is_superset(v, new[k]) for k, v in old.items())
    if isinstance(old, list):
        if not isinstance(new, list) or len(new) < len(old):
            return False
        # positional comparison first (ordered data such as ayahs)
        if all(is_superset(o, n) for o, n in zip(old, new)):
            return True
        # otherwise every old item must appear somewhere in new
        new_dump = {json.dumps(n, sort_keys=True, ensure_ascii=False) for n in new}
        return all(json.dumps(o, sort_keys=True, ensure_ascii=False) in new_dump for o in old)
    return old == new


# Urdu translation fields that may be corrected (v1.2.2 Urdu review): a dua
# row's "u" and a verse's "translation" inside assets/quran/chapters/ur/.
URDU_FIELDS = {"u", "translation"}


def same_except_urdu(old, new, key=None, urdu_file=False):
    """True if `new` equals `old` except for the text of Urdu fields."""
    if isinstance(old, dict):
        return (isinstance(new, dict) and set(old) == set(new) and
                all(same_except_urdu(v, new[k], k, urdu_file) for k, v in old.items()))
    if isinstance(old, list):
        return (isinstance(new, list) and len(old) == len(new) and
                all(same_except_urdu(o, n, key, urdu_file) for o, n in zip(old, new)))
    if isinstance(old, str) and isinstance(new, str) and key in URDU_FIELDS and urdu_file:
        return bool(new.strip())
    return old == new


# ---------- 1. file-level preservation ----------
old_files = git_files(BASE)
report = {"base": BASE, "files_checked": len(old_files), "identical": 0, "superset": 0, "urdu_edited": 0, "missing": [], "changed_lossy": []}
for f in old_files:
    if not os.path.exists(f):
        report["missing"].append(f)
        continue
    old = git_blob(BASE, f)
    new = open(f, "rb").read()
    if hashlib.sha256(old).digest() == hashlib.sha256(new).digest():
        report["identical"] += 1
        continue
    if f.endswith(".json"):
        try:
            if is_superset(json.loads(old), json.loads(new)):
                report["superset"] += 1
                continue
            urdu_file = f.startswith("assets/duas/texts/") or f.startswith("assets/quran/chapters/ur/")
            if same_except_urdu(json.loads(old), json.loads(new), urdu_file=urdu_file):
                report["urdu_edited"] += 1
                continue
        except Exception:
            pass
    report["changed_lossy"].append(f)


# ---------- 2. content counts ----------
def load(ref, path):
    if ref is None:
        return json.load(open(path, encoding="utf-8"))
    return json.loads(git_blob(ref, path))


def listdir(ref, d):
    if ref is None:
        return sorted(os.listdir(d))
    return sorted(os.path.basename(p) for p in git_files(ref, d) if os.path.dirname(p) == d)


def counts(ref):
    c = collections.OrderedDict()
    idx = load(ref, "assets/quran/surahs_index.json")
    c["surahs (index)"] = len(idx)
    ar_files = [f for f in listdir(ref, "assets/quran/chapters") if f.endswith(".json")]
    c["surah files (Arabic+English)"] = len(ar_files)
    ayahs = ar_nonempty = en_lines = 0
    for f in ar_files:
        s = load(ref, f"assets/quran/chapters/{f}")
        ayahs += len(s["verses"])
        ar_nonempty += sum(1 for v in s["verses"] if v.get("text", "").strip())
        en_lines += sum(1 for v in s["verses"] if v.get("translation", "").strip())
    c["ayahs (Arabic)"] = ar_nonempty
    c["ayah records"] = ayahs
    c["English translation lines"] = en_lines
    ur_files = [f for f in listdir(ref, "assets/quran/chapters/ur") if f.endswith(".json") and f != "index.json"]
    c["Urdu surah files"] = len(ur_files)
    ur_lines = 0
    for f in ur_files:
        s = load(ref, f"assets/quran/chapters/ur/{f}")
        ur_lines += sum(1 for v in s["verses"] if v.get("translation", "").strip())
    c["Urdu Quran translation lines"] = ur_lines
    items = load(ref, "assets/duas/index.json")["items"]
    c["dua/ziyarat items (index)"] = len(items)
    cats = collections.Counter(i["category"] for i in items)
    for k in sorted(cats):
        c[f"  category {k}"] = cats[k]
    text_files = [f for f in listdir(ref, "assets/duas/texts") if f.endswith(".json")]
    c["dua text files"] = len(text_files)
    rows = ar_rows = ur_rows = en_rows = 0
    for f in text_files:
        t = load(ref, f"assets/duas/texts/{f}")
        for r in t.get("rows", []):
            rows += 1
            ar_rows += 1 if (r.get("a") or "").strip() else 0
            ur_rows += 1 if (r.get("u") or "").strip() else 0
            en_rows += 1 if (r.get("e") or "").strip() else 0
    c["dua rows (all texts)"] = rows
    c["dua Arabic rows"] = ar_rows
    c["dua Urdu rows"] = ur_rows
    c["dua English rows"] = en_rows
    kafi = load(ref, "assets/library/kafi.json")
    c["al-Kafi chapters"] = sum(len(v["chapters"]) for v in kafi["volumes"])
    c["al-Kafi hadith"] = sum(len(ch["h"]) for v in kafi["volumes"] for ch in v["chapters"])
    nahj = load(ref, "assets/library/nahj.json")
    c["Nahj al-Balagha parts"] = len(nahj["parts"])
    c["Nahj al-Balagha items"] = sum(len(p["items"]) for p in nahj["parts"])
    c["Masumeen"] = len(load(ref, "assets/data/masumeen.json"))
    c["Calendar events"] = len(load(ref, "assets/data/shia_events.json"))
    c["font files"] = len([f for f in listdir(ref, "assets/fonts") if f.endswith(".ttf")])
    return c


before = counts(BASE)
after = counts(None)
report["counts"] = {k: {"before": before[k], "after": after.get(k)} for k in before}
lost = [k for k in before if (after.get(k) or 0) < before[k]]
report["count_regressions"] = lost

print(f"Base {BASE}: {report['files_checked']} asset files; identical {report['identical']}, "
      f"superset {report['superset']}, Urdu-text-only edits {report['urdu_edited']}, missing {len(report['missing'])}, lossy {len(report['changed_lossy'])}")
for f in report["missing"]:
    print("  MISSING", f)
for f in report["changed_lossy"]:
    print("  LOSSY", f)
print()
print(f"| Content | v0.2.8 ({BASE}) | redesign | status |")
print("|---|---:|---:|---|")
for k in before:
    a = after.get(k)
    st = "OK" if a == before[k] else ("superset" if (a or 0) > before[k] else "LOST")
    print(f"| {k.strip()} | {before[k]} | {a} | {st} |")
if out_json:
    json.dump(report, open(out_json, "w"), indent=1, ensure_ascii=False)
ok = not report["missing"] and not report["changed_lossy"] and not lost
print("\nRESULT:", "PASS - nothing lost" if ok else "FAIL")
sys.exit(0 if ok else 1)
