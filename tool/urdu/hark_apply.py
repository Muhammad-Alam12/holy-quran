"""Fill the recited lines that no published Urdu source covered (2026-12-04).

Order for each line that still has no Urdu:
  1. the same Arabic (normalised) elsewhere in the library with published Urdu
     (Mafatih/Najafi `mdc`, fzic) -> that Urdu and its source tag;
  2. a whole Qur'an verse -> Maududi Urdu from the bundled Qur'an (`quran`);
  3. tool/urdu/hark_lines.txt: Urdu written for this app line by line from the
     Arabic, in the idiom of the Najafi Mafatih translation, checked against
     the English and the neighbouring published Urdu (`us: "hark"`).
Also fixes Arabic copy errors found while translating (see ARABIC_FIXES).
Then recomputes ur_status / src_ur / ur_rows in assets/duas/index.json.
Run from the repo root: python3 tool/urdu/hark_apply.py
"""
import collections
import glob
import json
import re

ROOT = '.'


def norm(s):
    s = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u0610-\u061A]', '', s)
    for a, b in [('ٱ', 'ا'), ('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ى', 'ي'),
                 ('ة', 'ه'), ('ؤ', 'و'), ('ئ', 'ي'), ('ی', 'ي'), ('ک', 'ك')]:
        s = s.replace(a, b)
    s = re.sub(r'[^\u0621-\u064A ]', ' ', s)
    return ' '.join(s.split())


# Arafah tasbihat (Mafatih al-Jinan, a'mal of the day of Arafah): the
# tahmid / tahlil / takbir sections repeat the tasbih wording in the base
# data. Mafatih reads tahmidan ... tahmid al-hamidin etc.
ARABIC_FIXES = {182: None}  # handled by fix_arafah_tasbihat()

SECTION = [  # (prefix of the section's lines, masdar, its plural phrase, translit, English)
    ('وَالْحَمْدُ لِلّٰهِ', 'حَمْدًا', 'حَمْدَ الْحَامِدِيْنَ', ('ḥamdan', 'ḥamdal ḥāmidīn'), 'praise', 'the praise of all who praise'),
    ('وَلَا إِلٰهَ إِلَّا اللَّهُ', 'تَهْلِيلًا', 'تَهْلِيلَ الْمُهَلِّلِيْنَ', ('tahlīlan', 'tahlīlal muhallilīn'), 'a declaration of His oneness', 'the declaration of all who declare it'),
    ('وَاللَّهُ أَكْبَرُ', 'تَكْبِيرًا', 'تَكْبِيرَ الْمُكَبِّرِيْنَ', ('takbīran', 'takbīral mukabbirīn'), 'magnification', 'the magnification of all who magnify Him'),
]


def _loose(word):
    d = '[\u064B-\u0652\u0670]*'
    return d.join(word) + d


def fix_arafah_tasbihat(rows):
    """Arafah tasbihat (Mafatih al-Jinan, mafatih.duas.co/arafa-tasbihat): in
    the base data the tahmid / tahlil / takbir sections repeat the tasbih
    wording (tasbihan ... tasbih al-musabbihin, faḍlan kathiran). Mafatih
    reads: hamdan yafdulu hamd al-hamidin / hamdan kathiran; tahlilan ...
    tahlil al-muhallilin; takbiran ... takbir al-mukabbirin."""
    n = 0
    wrong = re.compile(_loose('تسبيحا') + '|' + _loose('تحميدا'))
    wrong_pl = re.compile('(' + _loose('تسبيح') + ' ' + _loose('المسبحين') + ')|('
                          + _loose('تحميد') + ' ' + _loose('الحامدين') + ')')
    fadl = re.compile('^' + _loose('فضلا') + ' ')
    section = None
    for r in rows:
        if 'i' in r and 'a' not in r:
            section = None
        a = r.get('a') or ''
        if not a:
            continue
        for sec in SECTION:
            if norm(a).startswith(norm(sec[0])):
                section = sec
        if section is None:
            continue
        pre, m, pl, (tm, tpl), en_m, en_pl = section
        a2 = wrong_pl.sub(pl, wrong.sub(m, a)) if norm(a).startswith(norm(pre)) else a
        if m == 'حَمْدًا':
            a2 = fadl.sub('حَمْدًا ', a2)
        t = r.get('t', '')
        t2 = (t.replace('tasbīḥal musabbiḥīn', tpl).replace('taḥmīdal ḥāmidīn', tpl)
              .replace('tasbīḥan', tm).replace('taḥmīdan', tm))
        if m == 'حَمْدًا':
            t2 = t2.replace('faḍlan kathīran', 'ḥamdan kathīran')
        if a2 != a or t2 != t:
            r['a'], r['t'] = a2, t2
            e = r.get('e', '')
            e = e.replace('the glorification of all who glorify', en_pl).replace('glorification', en_m)
            if m == 'حَمْدًا' and e.startswith('Much more superior'):
                pass
            r['e'] = e
            n += 1
    return n


PUBLISHED = ('mdc', 'fzic', 'quran')


def main():
    idx_path = f'{ROOT}/assets/duas/index.json'
    idx = json.load(open(idx_path))
    texts = {}
    for it in idx['items']:
        texts[it['id']] = json.load(open(f"{ROOT}/assets/duas/texts/{it['id']}.json"))

    fixed = fix_arafah_tasbihat(texts[182]['rows'])

    pool = collections.defaultdict(collections.Counter)
    for t in texts.values():
        for r in t['rows']:
            if r.get('u') and r.get('us') in PUBLISHED and r.get('a'):
                pool[norm(r['a'])][(r['u'], r['us'])] += 1

    quran = {}
    for f in glob.glob(f'{ROOT}/assets/quran/chapters/ur/*.json'):
        if f.endswith('index.json'):
            continue
        ch = json.load(open(f))
        for v in ch['verses']:
            k = norm(v['text'])
            if len(k) > 12:
                quran.setdefault(k, v['translation'])

    hark = {}
    for line in open(f'{ROOT}/tool/urdu/hark_lines.txt', encoding='utf-8'):
        line = line.rstrip('\n')
        if not line.strip():
            continue
        tid, i, u = line.split('|', 2)
        hark[(int(tid), int(i))] = u.strip()

    used = collections.Counter()
    for tid, t in texts.items():
        for i, r in enumerate(t['rows']):
            if not (r.get('a') or '').strip() or (r.get('u') or '').strip():
                continue
            k = norm(r['a'])
            if k in pool:
                (u, us), _ = pool[k].most_common(1)[0]
                r['u'], r['us'] = u, us
                used['reuse-' + us] += 1
            elif k in quran:
                r['u'], r['us'] = quran[k], 'quran'
                used['quran'] += 1
            elif (tid, i) in hark:
                r['u'], r['us'] = hark[(tid, i)], 'hark'
                used['hark'] += 1
            else:
                used['missing'] += 1
                print('still missing', tid, i, r['a'])

    src_name = {'mdc': 'mafatih-najafi', 'fzic': 'fzic', 'quran': 'quran-maududi',
                'duas.pro': 'duas.pro', 'hark': 'hark'}
    order = ['mafatih-najafi', 'fzic', 'quran-maududi', 'hark', 'duas.pro']
    statuses = collections.Counter()
    for it in idx['items']:
        t = texts[it['id']]
        rows = [r for r in t['rows'] if (r.get('a') or '').strip()]
        withu = [r for r in rows if (r.get('u') or '').strip()]
        srcs = {src_name[r['us']] for r in withu}
        if not withu:
            st = 'needs_review'
        elif len(withu) < len(rows):
            st = 'partial'
        elif 'duas.pro' in srcs:
            st = 'mixed'
        elif 'hark' in srcs:
            st = 'complete'
        else:
            st = 'verified'
        it['ur_status'] = st
        it['src_ur'] = [s for s in order if s in srcs]
        it['ur_rows'] = f'{len(withu)}/{len(rows)}'
        statuses[st] += 1
        with open(f"{ROOT}/assets/duas/texts/{it['id']}.json", 'w', encoding='utf-8') as f:
            json.dump(t, f, ensure_ascii=False, separators=(',', ':'))
    with open(idx_path, 'w', encoding='utf-8') as f:
        json.dump(idx, f, ensure_ascii=False, separators=(',', ':'))
    print('arabic fixes', fixed, dict(used), dict(statuses))


if __name__ == '__main__':
    main()
