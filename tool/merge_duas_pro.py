"""Merge duas.pro (Arabic/English/translit/Urdu, line-aligned) into the
bundled dua library. A duas.pro text that matches an existing entry replaces
its rows (same id, so favourites survive); others are added as new entries.

Usage: python3 tool/merge_duas_pro.py <duas_pro_dir>
"""
import glob, json, os, re, sys

SRC = sys.argv[1]
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'duas')
index = json.load(open(os.path.join(ROOT, 'index.json')))
by_name = {i['name'].strip(): i for i in index['items']}
by_id = {i['id']: i for i in index['items']}

MAP = {
    'dua-kumayl': 8, 'dua-tawassul': 9, 'dua-aahad': 10, 'dua-nudbah': 14,
    'ziyarat-warith': 15, 'dua-hadithkisa': 16, 'dua-mashlool': 18,
    'ziyarat-aal-yaseen': 22, 'ziyarat-ashura': 23, 'dua-mujeer': 53,
    'ziyarat-ladykhadija': 98, 'dua-munajat-ali-kufa': 107,
    'ziyarat-aminallah-imam-ali': 108, 'dua-tawba': 109,
    'dua-makaramakhlaq': 110, 'dua-abu-hamza-thumali': 111,
    'dua-jawshan-kabir': 112, 'dua-jawshan-sagheer': 360,
    'dua-wahda': 362, 'dua-baha': 416, 'ziyarat-laylatul-qadr': 417,
    'dua-hujjat': 358, 'ziyarat-imam-hussayn-eid': 34,
    'dua-saturday': 303, 'ziyarat-saturday': 304, 'dua-sunday': 305,
    'ziyarat-sunday': 306, 'dua-monday': 307, 'ziyarat-monday': 308,
    'dua-tuesday': 309, 'ziyarat-tuesday': 310, 'dua-wednesday': 311,
    'ziyarat-wednesday': 312, 'dua-thursday': 313, 'ziyarat-thursday': 314,
    'dua-friday': 315, 'ziyarat-friday': 316,
}
# Category for texts that have no counterpart.
NEW_CAT = {
    'dua-arafat': 'dhulhijjah', 'dua-iftitah': 'ramadhan',
    'dua-iftar': 'ramadhan', 'dua-tasbih-suhoor': 'ramadhan',
    'dua-eid-maghrib-isha': 'muharram_eid', 'dua-eid-takbirat': 'muharram_eid',
    'dua-qunoot-eid': 'muharram_eid', 'dua-al-hajj': 'dhulhijjah',
    'dua-amaal-quran': 'ramadhan', 'ziyarat-fatima-zahra': 'ziyarat',
}

def rows_of(d):
    out = []
    for ln in d['lines']:
        r, head = {}, None
        for t in ln['translations']:
            if t.get('section_title') and t['language'] == 'en':
                head = t['section_title'].strip()
            txt = (t.get('text') or '').strip()
            key = {'ar': 'a', 'en': 'e', 'translit': 't', 'ur': 'u'}.get(t['language'])
            if key and txt:
                r[key] = txt
        if head:
            out.append({'h': head})
        if 'a' in r:
            r['n'] = str(ln['line_number'])
            out.append(r)
        elif 'e' in r:
            out.append({'i': r['e']})
    return out

next_id = max(by_id) + 1
replaced, added = [], []
for f in sorted(glob.glob(os.path.join(SRC, 'duas', '*.json'))):
    d = json.load(open(f))['data']
    slug = d['slug']
    rows = rows_of(d)
    if not any('u' in r for r in rows) or not any('a' in r for r in rows):
        continue
    target = MAP.get(slug)
    m = re.match(r'^(\d+)-', slug)
    if target is None and d.get('book') == 'sahifa-sadschadiyya':
        num = int(m.group(1)) if m else {
            'blessings-on-bearers-of-throne-and-angels': 3,
            'blessings-on-followers-and-attestors-to-prophets': 4,
            'prayer-for-people-under-guardianship': 5}.get(slug)
        it = by_name.get(f'Dua {num} - Sahifat Sajjadiyyah')
        target = it['id'] if it else None
    rm = re.match(r'dua-ramadan-(\d+)$', slug)
    if target is None and rm:
        it = by_name.get(f'Ramadhan Dua Day {int(rm.group(1))}')
        target = it['id'] if it else None
    if target is not None:
        info = by_id[target]
    else:
        info = {'id': next_id, 'name': d['title'].get('translit') or d['title']['en'],
                'category': NEW_CAT.get(slug, 'ziyarat' if slug.startswith('ziyarat') else 'famous')}
        next_id += 1
        index['items'].append(info)
        by_id[info['id']] = info
        added.append((info['id'], slug))
    if target is not None:
        replaced.append((target, slug))
    info['lines'] = len(rows)
    info['opening'] = next(r['a'] for r in rows if 'a' in r)
    info['name_ar'] = d['title'].get('ar')
    info['name_ur'] = d['title'].get('ur')
    info['src'] = 'duas.pro'
    info['slug'] = slug
    json.dump({'id': info['id'], 'name': info['name'], 'src': 'duas.pro',
               'rows': rows},
              open(os.path.join(ROOT, 'texts', f"{info['id']}.json"), 'w'),
              ensure_ascii=False, separators=(',', ':'))

index['source'] = {
    'primary': index.get('source'),
    'urdu': 'duas.pro Shia Duas API (github.com/duas-pro/shia-duas-api) — '
            'Arabic, English, transliteration and Urdu, line by line',
}
json.dump(index, open(os.path.join(ROOT, 'index.json'), 'w'),
          ensure_ascii=False, separators=(',', ':'))
print('replaced', len(replaced), 'added', len(added))
print('added:', added)
