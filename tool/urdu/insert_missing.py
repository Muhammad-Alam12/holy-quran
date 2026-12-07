"""Insert recited lines that our texts lack but their Mafatih al-Jinan page has
(found by tool/urdu/completeness.py; reviewed list in mafatih_additions.json).

Each added row: Arabic from Mafatih (its Urdu-style letters converted to the
standard Arabic letters the rest of the library uses), Urdu from Mafatih
(`us: "mdc"`), English written for the app, and `src: "mafatih"` so the row's
origin stays visible. Rows go right after the last of our rows the alignment
placed before them; Ziyarat Aal-Yasin's closing dua (missing entirely) is
appended after a rubric row. Idempotent: lines already present are skipped.
Run from the repo root.
"""
import json
import re
import sys

sys.path.insert(0, 'tool/urdu')
from completeness import gaps  # noqa: E402
from mdc_exact import MDC, norm  # noqa: E402

TAIL_RUBRIC = {22: 'Then recite:'}
PRAYER_RUBRIC = 'After the two-rak\u2018ah prayer of ziyarat, recite:'


def to_arabic(s):
    s = s.replace('ﷲ', 'اللّٰه')
    s = re.sub('ی(?=ٰ)', 'ى', s)          # alif maqsura with dagger alif
    s = re.sub('(?<=[َٰ])ی(?=[\\s،۔.,]|$)', 'ى', s)
    for a, b in [('ی', 'ي'), ('ہ', 'ه'), ('ھ', 'ه'), ('ۃ', 'ة'), ('ٲ', 'أ'),
                 ('ٳ', 'إ'), ('ۂ', 'هٔ'), ('ك', 'ك'), ('۔', '')]:
        s = s.replace(a, b)
    return ' '.join(s.split())


def key(s):
    return ''.join(re.sub(r'\bو ?', ' ', norm(s)).split())


def main():
    adds = json.load(open('tool/urdu/mafatih_additions.json'))
    by_id = {}
    for x in adds:
        by_id.setdefault(x['id'], {})[key(x['a_mafatih'])] = x
    mdc = json.load(open(MDC))
    idx = {i['id']: i for i in json.load(open('assets/duas/index.json'))['items']}
    total = 0
    for tid, want in by_id.items():
        slug = idx[tid]['src_ur_page'].rstrip('/').split('/')[-1]
        p = f'assets/duas/texts/{tid}.json'
        t = json.load(open(p))
        rows = t['rows']
        recited = [r for r in rows if r.get('a')]
        whole = key(' '.join(r['a'] for r in recited))
        inserts = {}   # id(row) -> list of new rows to put after it
        placed = set()
        for o, pr in gaps(recited, mdc[slug]['rows']):
            k = key(pr['a'])
            if k in want and k not in whole and k not in placed and o is not None:
                inserts.setdefault(id(recited[o]), []).append(pr['a'])
                placed.add(k)
        tail = [x for k, x in want.items() if k not in placed and k not in whole]
        if not inserts and not tail:
            continue
        out = []
        for r in rows:
            out.append(r)
            for a in inserts.get(id(r), []):
                x = want[key(a)]
                if norm(a).startswith(norm('اللهم اني صليت')) or norm(a).startswith(norm('اللهم اني لك صليت')):
                    out.append({'i': PRAYER_RUBRIC})
                out.append({'a': to_arabic(x['a_mafatih']), 'e': x['e'], 'u': x['u'],
                            'us': 'mdc', 'src': 'mafatih'})
                total += 1
        if tail and tid in TAIL_RUBRIC:
            out.append({'i': TAIL_RUBRIC[tid]})
            for x in tail:
                out.append({'a': to_arabic(x['a_mafatih']), 'e': x['e'], 'u': x['u'],
                            'us': 'mdc', 'src': 'mafatih'})
                total += 1
        t['rows'] = out
        with open(p, 'w', encoding='utf-8') as f:
            json.dump(t, f, ensure_ascii=False, separators=(',', ':'))
        idx[tid]['lines'] = len(out)
    ij = json.load(open('assets/duas/index.json'))
    for it in ij['items']:
        it['lines'] = idx[it['id']]['lines']
    with open('assets/duas/index.json', 'w', encoding='utf-8') as f:
        json.dump(ij, f, ensure_ascii=False, separators=(',', ':'))
    print('inserted', total, 'of', len(adds))


if __name__ == '__main__':
    main()
