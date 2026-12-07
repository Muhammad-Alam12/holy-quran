"""Replace Urdu that is not from a published source (`hark`, `duas.pro`) with the
published Mafatih al-Jinan Urdu (Najafi et al., mafatih.duas.co) wherever the
same Arabic line (normalised) is on a Mafatih page.

1. the text's own Mafatih page (`src_ur_page`) first, then
2. any Mafatih page, when that Arabic has a single Urdu rendering there.
A line that only matches after joining two or three consecutive Mafatih lines
is also accepted (Mafatih splits some of our lines in two).

Input: /workspace/work/mdc/mdc.json from parse_mafatih_duas_co.py.
Run from the repo root after hark_apply.py, then run hark_apply.py again to
recompute statuses.
"""
import collections
import json
import re
import sys

MDC = '/workspace/work/mdc/mdc.json'


def norm(s):
    s = s.replace('ﷲ', 'الله')
    s = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u0610-\u061A\u06E1]', '', s)
    for a, b in [('ٱ', 'ا'), ('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ٲ', 'ا'), ('ٳ', 'ا'),
                 ('ى', 'ي'), ('ی', 'ي'), ('ې', 'ي'), ('ة', 'ه'), ('ۃ', 'ه'), ('ہ', 'ه'),
                 ('ھ', 'ه'), ('ۀ', 'ه'), ('ؤ', 'و'), ('ٶ', 'و'), ('ئ', 'ي'), ('ک', 'ك'),
                 ('ء', '')]:
        s = s.replace(a, b)
    s = re.sub(r'[^\u0621-\u064A ]', ' ', s)
    return ' '.join(s.split())


def page_index(rows):
    """norm(arabic) -> urdu for single lines and joins of 2-3 lines."""
    ar = [r for r in rows if r.get('a') and r.get('u')]
    out = {}
    for i in range(len(ar)):
        for k in (1, 2, 3):
            if i + k > len(ar):
                break
            key = norm(' '.join(x['a'] for x in ar[i:i + k]))
            out.setdefault(key, ' '.join(x['u'] for x in ar[i:i + k]))
    return out


def main(only=('hark', 'duas.pro')):
    mdc = json.load(open(MDC))
    pages = {slug: page_index(v['rows']) for slug, v in mdc.items()}
    glob = collections.defaultdict(set)
    for v in mdc.values():
        for r in v['rows']:
            if r.get('a') and r.get('u'):
                glob[norm(r['a'])].add(r['u'])
    idx = json.load(open('assets/duas/index.json'))
    changed = collections.Counter()
    for it in idx['items']:
        slug = (it.get('src_ur_page') or '').rstrip('/').split('/')[-1]
        own = pages.get(slug, {})
        p = f"assets/duas/texts/{it['id']}.json"
        t = json.load(open(p))
        dirty = False
        for r in t['rows']:
            if not r.get('a') or r.get('us') not in only:
                continue
            k = norm(r['a'])
            if len(k) < 6:
                continue
            u = own.get(k)
            if u is None and len(glob.get(k, ())) == 1:
                u = next(iter(glob[k]))
            if u:
                changed[r['us']] += 1
                r['u'], r['us'] = u, 'mdc'
                dirty = True
        if dirty:
            with open(p, 'w', encoding='utf-8') as f:
                json.dump(t, f, ensure_ascii=False, separators=(',', ':'))
    print('replaced with Mafatih Urdu:', dict(changed))


if __name__ == '__main__':
    main(*sys.argv[1:])
