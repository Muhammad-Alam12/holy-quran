"""Step 1 of the monthly A'mal audit: list every Mafatih al-Jinan section of
the 12 Hijri months (mafatih.duas.co, Urdu tr. Najafi et al.) and compare its
recited Arabic with the bundled texts (assets/duas).

Input: SRC dir with mdc.json (parsed pages, tool/urdu/parse_mafatih_duas_co.py)
and tree.json (month index -> section pages). Output: SRC/classified.json.
Usage: python3 tool/amal/classify.py <SRC>
"""
import json, re, sys, os, collections

SRC = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
R = os.path.join(ROOT, 'assets', 'duas')
idx = json.load(open(R + '/index.json'))['items']
mdc = json.load(open(SRC + '/mdc.json'))
tree = json.load(open(SRC + '/tree.json'))

MONTHS = ['muharram', 'safar', 'rabi-awal', 'rabi-sani', 'jamadi-awal', 'jamadi-sani',
          'rajab', 'shaban', 'ramadan', 'shawal', 'zeeqad', 'zilhajj']


def norm(s):
    s = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]', '', s)
    for a, b in [('ٲ', 'ا'), ('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ٱ', 'ا'), ('ى', 'ي'), ('ی', 'ي'),
                 ('ک', 'ك'), ('ة', 'ه'), ('ۃ', 'ه'), ('ھ', 'ه'), ('ہ', 'ه'), ('ۀ', 'ه'), ('ﷲ', 'الله'),
                 ('ؤ', 'و'), ('ئ', 'ي'), ('ۓ', 'ي'), ('ے', 'ي')]:
        s = s.replace(a, b)
    return re.sub(r'[^\u0621-\u064A]', '', s)


def sh(s, k=6):
    return {s[i:i + k] for i in range(max(0, len(s) - k + 1))}


texts = {}
for d in idx:
    t = json.load(open(f"{R}/texts/{d['id']}.json"))
    texts[d['id']] = sh(norm(''.join(r.get('a', '') for r in t['rows'])))
mapped = collections.defaultdict(list)
for d in idx:
    v = d.get('src_ur_page')
    for u in ([v] if isinstance(v, str) else (v or [])):
        mapped[u.rstrip('/').split('/')[-1]].append(d['id'])

INDEX_PAGES = {s for s, v in tree.items() if v['depth'] == 0 and not mdc.get(s, {}).get('rows')}


def row_cover(a):
    """(best id, fraction) of this recited line found in one bundled text."""
    S = sh(norm(a))
    if len(S) < 3:
        return None, 0.0
    best = (None, 0.0)
    for i, T in texts.items():
        c = len(S & T) / len(S)
        if c > best[1]:
            best = (i, c)
    return best


# Entry list in Mafatih order.
subs = [l.split('\t') for l in open(SRC + '/subs.tsv').read().split('\n') if l]
order = []
seen = set()
for m in MONTHS:
    if m in ('rabi-sani', 'jamadi-awal'):
        order.append((m, m, None))  # the month page itself holds the a'mal
    for mm, s in subs:
        if mm != m:
            continue
        if s in INDEX_PAGES:
            for c, _ in tree[s]['links']:
                if c not in seen:
                    seen.add(c); order.append((m, c, s))
        elif s not in seen:
            seen.add(s); order.append((m, s, None))
        # unbundled child sections referenced from a content page
        if s not in INDEX_PAGES:
            for c, _ in tree[s]['links']:
                if c in seen or c.startswith('sura-') or mapped.get(c) or c in INDEX_PAGES:
                    continue
                if mdc.get(c, {}).get('rows') and any('a' in r for r in mdc[c]['rows']):
                    seen.add(c); order.append((m, c, s))

out = []
for m, s, parent in order:
    rows = mdc.get(s, {}).get('rows', [])
    rec = [r for r in rows if 'a' in r]
    covs = [row_cover(r['a']) for r in rec]
    good = [c for c in covs if c[0] is not None]
    covered = sum(1 for c in good if c[1] >= 0.7)
    frac = covered / len(good) if good else None
    ids = mapped.get(s, [])
    cov_ids = collections.Counter(c[0] for c in good if c[1] >= 0.7)
    if rec:
        status = 'present' if frac >= 0.8 else ('incomplete' if frac >= 0.2 or ids else 'missing')
    else:
        status = 'present' if ids else 'missing'
    numbered = sum(1 for r in rows if 'i' in r and re.match(r'\s*﴿\s*[۰-۹0-9]+\s*﴾', r['i']))
    out.append(dict(month=MONTHS.index(m) + 1, slug=s, parent=parent, title_ur=mdc.get(s, {}).get('title'),
                    recited=len(rec), instructions=sum(1 for r in rows if 'i' in r), numbered=numbered,
                    covered=covered, coverage=None if frac is None else round(frac, 3),
                    mapped_ids=ids, covering_ids=[i for i, _ in cov_ids.most_common()],
                    links=tree.get(s, {}).get('links', []), status=status,
                    row_cover=[[c[0], round(c[1], 2)] for c in covs]))
json.dump(out, open(SRC + '/classified.json', 'w'), ensure_ascii=False, indent=1)
cnt = collections.Counter((o['month'], o['status']) for o in out)
for mo in range(1, 13):
    print(mo, {k: cnt[(mo, k)] for k in ('present', 'incomplete', 'missing')})
print(len(out), collections.Counter(o['status'] for o in out))
