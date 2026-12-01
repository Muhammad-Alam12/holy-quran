"""Build offline Nahj al-Balagha and Al-Kafi (human-translated subset) from
ThaqalaynData (github.com/narmafraz/ThaqalaynData, CC0-1.0).

Usage: python3 tool/build_library.py <raw_dir>
"""
import json, os, re, sys
from collections import OrderedDict

RAW = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'library')
os.makedirs(OUT, exist_ok=True)

def clean(s):
    if s is None:
        return None
    s = re.sub(r'<sup>\s*([^<]*?)\s*</sup>', r' (\1)', s)
    s = re.sub(r'<br\s*/?>', '\n', s)
    s = re.sub(r'<[^>]+>', '', s)
    s = s.replace('&nbsp;', ' ').replace('&amp;', '&')
    s = re.sub(r'[ \t]+', ' ', s)
    return s.strip()

# ---------- Nahj al-Balagha ----------
n = json.load(open(os.path.join(RAW, 'thaqalayn_nahj_al_balagha', 'nahj_al_balagha.json')))
PARTS = {'1': 'Sermons', '2': 'Letters', '3': 'Sayings'}
parts = OrderedDict((k, OrderedDict()) for k in PARTS)
for r in n['records']:
    _, part, item, para = r['ref'].split(':')
    tr = r['translations']
    if 'en.sayed-ali-raza' in tr:
        e, es = tr['en.sayed-ali-raza'], 'h'
    else:
        e, es = tr.get('en.ai'), 'ai'
    it = parts[part].setdefault(item, {'n': int(item), 't': clean(r['chapter_title_en']),
                                      'ta': r.get('chapter_title_ar'), 'p': []})
    p = {'a': clean(r['arabic']), 'e': clean(e), 'es': es, 'url': r.get('source_url')}
    if tr.get('ur.ai'):
        p['u'] = clean(tr['ur.ai'])
    it['p'].append(p)
nahj = {
    'source': 'ThaqalaynData (CC0-1.0), from thaqalayn.net. Human English: Sayed Ali Raza; '
              'other English and all Urdu are machine translations (marked).',
    'parts': [{'key': k, 'title': PARTS[k], 'items': list(v.values())} for k, v in parts.items()],
}
json.dump(nahj, open(os.path.join(OUT, 'nahj.json'), 'w'), ensure_ascii=False, separators=(',', ':'))

# ---------- Al-Kafi (only hadith with a human English translation) ----------
k = json.load(open(os.path.join(RAW, 'thaqalayn_al_kafi', 'al_kafi.json')))
NAMES = {'en.hubeali': 'HubeAli.com', 'en.sarwar': 'Shaykh Muhammad Sarwar'}
vols = OrderedDict()
count = 0
for r in k['records']:
    tr = r['translations']
    key = next((t for t in ('en.hubeali', 'en.sarwar') if t in tr), None)
    if not key:
        continue
    _, vol, book, chap, num = r['ref'].split(':')
    v = vols.setdefault(vol, OrderedDict())
    c = v.setdefault(f'{book}:{chap}', {'ref': f'{vol}:{book}:{chap}',
                                         't': clean(r['chapter_title_en']),
                                         'ta': r.get('chapter_title_ar'), 'h': []})
    h = {'n': int(num), 'a': clean(r['arabic']), 'e': clean(tr[key]), 'tr': NAMES[key],
         'g': [clean(g) for g in (r.get('gradings') or [])]}
    if r.get('isnad'):
        h['i'] = clean(r['isnad'])
    if tr.get('ur.ai'):
        h['u'] = clean(tr['ur.ai'])
    c['h'].append(h)
    count += 1
kafi = {
    'source': 'Al-Kafi by Shaykh al-Kulayni, from ThaqalaynData (CC0-1.0) / thaqalayn.net. '
              'Only hadith with a human English translation are included. Gradings are '
              'quoted as given by Allamah al-Majlisi (Mir\'at al-Uqul) and Shaykh al-Behbudi '
              '(Sahih al-Kafi). Urdu is machine translation.',
    'count': count,
    'volumes': [{'v': int(vk), 'chapters': list(vv.values())} for vk, vv in sorted(vols.items(), key=lambda x: int(x[0]))],
}
json.dump(kafi, open(os.path.join(OUT, 'kafi.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
print('nahj items', sum(len(p['items']) for p in nahj['parts']), 'kafi', count)
