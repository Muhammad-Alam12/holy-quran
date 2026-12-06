"""Step 2: build assets/data/monthly_amal.json from the classified Mafatih
sections (tool/amal/classify.py).

Every section of Mafatih al-Jinan's chapter on the 12 Hijri months becomes
one entry. Its rows are taken verbatim from mafatih.duas.co (Arabic and the
published Urdu translation of Allama Riaz Hussain Najafi et al.). A run of
recited lines that the app already has is replaced by a link to that text
(assets/duas id), so no bundled text is duplicated. Sub-sections that are
bundled texts become links; Qur'an surahs become links to the Quran reader.

Usage: python3 tool/amal/build_monthly_amal.py <SRC>
"""
import json, os, re, sys, collections

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from titles import title, MONTH_EN  # noqa: E402
from summaries import SUMMARY_EN  # noqa: E402

SRC = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'data', 'monthly_amal.json')
cls = json.load(open(SRC + '/classified.json'))
mdc = json.load(open(SRC + '/mdc.json'))
cov_all = json.load(open(SRC + '/coverage.json'))
idx = {d['id']: d for d in json.load(open(os.path.join(ROOT, 'assets/duas/index.json')))['items']}

MONTH_AR = ['مُحَرَّم', 'صَفَر', 'رَبِيع الأَوَّل', 'رَبِيع الثَّانِي', 'جُمَادَى الأُولَى', 'جُمَادَى الثَّانِيَة',
            'رَجَب', 'شَعْبَان', 'رَمَضَان', 'شَوَّال', 'ذُو القَعْدَة', 'ذُو الحِجَّة']
MONTH_UR = ['محرم', 'صفر', 'ربیع الاول', 'ربیع الثانی', 'جمادی الاول', 'جمادی الثانی',
            'رجب', 'شعبان', 'رمضان', 'شوال', 'ذیقعد', 'ذی الحجہ']
SURAHS = {'sura-ankaboot': 29, 'sura-room': 30, 'sura-dukhan': 44}
entry_slugs = {o['slug'] for o in cls}


def _norm(s):
    s = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]', '', s)
    for a, b in [('ٲ', 'ا'), ('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ٱ', 'ا'), ('ى', 'ي'), ('ی', 'ي'),
                 ('ک', 'ك'), ('ة', 'ه'), ('ۃ', 'ه'), ('ھ', 'ه'), ('ہ', 'ه'), ('ۀ', 'ه'), ('ﷲ', 'الله'),
                 ('ؤ', 'و'), ('ئ', 'ي'), ('ۓ', 'ي'), ('ے', 'ي')]:
        s = s.replace(a, b)
    return re.sub(r'[^\u0621-\u064A]', '', s)


def _sh(s, k=6):
    return {s[i:i + k] for i in range(max(0, len(s) - k + 1))}


_text_sh = {}


def text_sh(i):
    if i not in _text_sh:
        t = json.load(open(os.path.join(ROOT, f'assets/duas/texts/{i}.json')))
        _text_sh[i] = _sh(_norm(''.join(r.get('a', '') for r in t['rows'])))
    return _text_sh[i]


def norm_len(a):
    return len(re.sub(r'[^\u0621-\u064A]', '', re.sub(r'[\u064B-\u065F\u0670]', '', a)))


def build_steps(o):
    rows = mdc.get(o['slug'], {}).get('rows', [])
    links = {t.strip(): c for c, t in o['links']}
    mapped = set(o['mapped_ids'])
    rc = iter(o['row_cover'])
    # 1) mark each recited row covered (-> id) or not
    marked = []
    for r in rows:
        if 'a' in r:
            i, c = next(rc)
            S = _sh(_norm(r['a']))
            for mi in o['mapped_ids']:  # prefer this section's own bundled text
                if S and len(S & text_sh(mi)) / len(S) >= 0.7:
                    i, c = mi, 1.0
                    break
            marked.append([r, i if (i is not None and c >= 0.7) else None])
        else:
            marked.append([r, None])
    # fill short gaps: an uncovered recited line between two lines of the
    # same bundled text (<= 3 lines) is a variant of that text, and a short
    # closing line right after such a text ends it.
    # a covered row stays a link only when it is credible: the id is one of
    # this section's bundled texts, or the same id covers >= 3 consecutive
    # lines, or the line is long. Short common phrases stay inline.
    k = 0
    while k < len(marked):
        r, i = marked[k]
        if i is None or 'a' not in r:
            k += 1
            continue
        j = k
        while j < len(marked) and 'a' in marked[j][0] and marked[j][1] == i:
            j += 1
        run = marked[k:j]
        ok = i in mapped or len(run) >= 3 or all(norm_len(x[0]['a']) >= 40 for x in run)
        if not ok:
            for x in run:
                x[1] = None
        k = j
    # audit status from credible coverage only
    rec0 = [x for x in marked if 'a' in x[0]]
    cov = sum(1 for x in rec0 if x[1] is not None)
    if rec0:
        frac = cov / len(rec0)
        o['status'] = 'present' if frac >= 0.8 else ('incomplete' if cov or mapped else 'missing')
    else:
        o['status'] = 'present' if mapped else 'missing'
    o['covered'] = cov
    variants = []
    rec = [x for x in marked if 'a' in x[0]]
    for k, x in enumerate(rec):
        if x[1] is not None:
            continue
        prev = next((rec[j][1] for j in range(k - 1, max(-1, k - 4), -1) if rec[j][1] is not None), None)
        nxt = next((rec[j][1] for j in range(k + 1, min(len(rec), k + 4)) if rec[j][1] is not None), None)
        if prev is not None and prev == nxt and prev in mapped:
            x[1] = prev
        elif o['status'] == 'present' and (prev in mapped or nxt in mapped):
            # a section already in the app: a stray line next to its text is
            # a variant reading of that text (listed in the audit, not added)
            x[1] = prev if prev in mapped else nxt
            variants.append(x[0]['a'])
    for k, x in enumerate(marked):
        if x[1] is None and 'a' in x[0] and k > 0 and marked[k - 1][1] in mapped \
                and norm_len(x[0]['a']) < 25 and (k + 1 == len(marked) or 'a' not in marked[k + 1][0]):
            x[1] = marked[k - 1][1]
    steps, linked = [], set()
    o['variants'] = variants

    def add_link(i):
        if i not in linked:
            linked.add(i)
            steps.append({'link': i})

    for r, i in marked:
        if 'a' in r:
            if i is not None:
                add_link(i)
            else:
                st = {'a': r['a'], 'u': r['u'], 'us': 'mdc'}
                steps.append(st)
            continue
        t = r['i'].strip()
        c = links.get(t)
        if c is not None:
            if c in SURAHS:
                steps.append({'surah': SURAHS[c], 'i': t})
                continue
            ids = cov_all.get(c, {}).get('mapped') or \
                  [i for f, i in cov_all.get(c, {}).get('arcover', [])[:1] if f >= 0.8]
            if c in entry_slugs and c != o['slug'] and not cls_by_slug[c]['mapped_ids'] \
                    and cls_by_slug[c]['status'] != 'present':
                steps.append({'entry': entry_id(cls_by_slug[c]), 'i': t})
                continue
            if ids:
                for d in ids:
                    add_link(d)
                continue
        steps.append({'i': t})
    # sub-section links that had no matching rubric line
    for c, t in o['links']:
        if c in SURAHS and not any(s.get('surah') == SURAHS[c] for s in steps):
            steps.append({'surah': SURAHS[c], 'i': t})
        for d in cov_all.get(c, {}).get('mapped', []):
            if c != o['slug']:
                add_link(d)
    for d in o['mapped_ids']:
        add_link(d)
    return steps


def entry_id(o):
    return f"amal.{o['month']:02d}.{o['slug']}"


cls_by_slug = {o['slug']: o for o in cls}
missing_summary = []
months = []
for m in range(1, 13):
    ents = []
    for o in [x for x in cls if x['month'] == m]:
        en, day, time = title(o['slug'], m)
        steps = build_steps(o)
        added = sum(1 for s in steps if 'a' in s) + sum(1 for s in steps if 'i' in s and 'surah' not in s and 'entry' not in s)
        n_added = sum(1 for s in steps if 'a' in s)
        status = {'present': 'present', 'incomplete': 'completed', 'missing': 'added'}[o['status']]
        e = {
            'id': entry_id(o),
            'month': m,
            'day': day,
            'time': time,
            'title_en': en,
            'title_ur': o['title_ur'],
            'status': status,
            'ids': [s['link'] for s in steps if 'link' in s],
            'steps': steps,
            'source': {
                'book': "Mafatih al-Jinan (Shaykh Abbas Qummi), chapter on the a'mal of the months",
                'section_ur': o['title_ur'],
                'url': f"https://mafatih.duas.co/{o['slug']}",
                'urdu': 'Allama Riaz Hussain Najafi, Allama Syed Niaz Hussain Naqvi, Maulana Muhammad Ali Fazil (published Urdu translation of Mafatih al-Jinan)',
            },
            'audit': {'before': o['status'], 'recited': o['recited'], 'covered': o['covered'],
                      'instructions': o['instructions'], 'recited_lines_in_entry': n_added, 'numbered_amal': o['numbered'],
                      'variant_lines_not_added': len(o.get('variants', []))},
        }
        if o['slug'] in SUMMARY_EN:
            e['summary_en'] = SUMMARY_EN[o['slug']]
        elif o['status'] != 'present':
            missing_summary.append(o['slug'])
        for d in e['ids']:
            assert d in idx, d
        ents.append(e)
    months.append({'month': m, 'name_en': MONTH_EN[m - 1], 'name_ar': MONTH_AR[m - 1], 'name_ur': MONTH_UR[m - 1],
                   'entries': ents})

if missing_summary:
    raise SystemExit('no English summary for ' + ' '.join(missing_summary))
data = {
    'note': ("A'mal of the 12 Hijri months, one entry per section of Mafatih al-Jinan. Rows are verbatim from "
             "mafatih.duas.co (Arabic + published Urdu translation). 'link' = a text already in assets/duas "
             "(not duplicated); 'surah' = open that surah in the Quran reader; 'entry' = another entry here. "
             "title_en and summary_en are app-written English. status: present (already in the app; links), "
             "completed (was incomplete; the missing lines are here), added (new in v1.3.0)."),
    'source': {
        'book': 'Mafatih al-Jinan, Shaykh Abbas Qummi',
        'site': 'https://mafatih.duas.co (Mafatih al-Jinan with Urdu, line by line)',
        'urdu': 'Allama Riaz Hussain Najafi, Allama Syed Niaz Hussain Naqvi, Maulana Muhammad Ali Fazil',
        'fetched': '2026-12-06',
        'licence': 'No licence stated on the site; reproduced with attribution like the existing Mafatih Urdu (see SOURCES.md).',
    },
    'months': months,
}
json.dump(data, open(OUT, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
c = collections.Counter((e['month'], e['status']) for mo in months for e in mo['entries'])
for m in range(1, 13):
    print(m, MONTH_EN[m - 1], {k: c[(m, k)] for k in ('present', 'completed', 'added')})
print('entries', sum(len(mo['entries']) for mo in months), 'recited rows added',
      sum(1 for mo in months for e in mo['entries'] for s in e['steps'] if 'a' in s),
      'size', os.path.getsize(OUT))
