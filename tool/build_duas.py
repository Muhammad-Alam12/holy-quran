"""Builds assets/duas from the Ahlul Bayt Treasures dataset (MIT).
Source: https://github.com/KazTronics/AhlulBayt_Treasures (duas_data.json v1.0.1).
Text is copied verbatim; only categories are added from the title."""
import json, os, re, sys
src = sys.argv[1]
out = 'assets/duas'
data = json.load(open(src, encoding='utf-8'))
os.makedirs(f'{out}/texts', exist_ok=True)
for f in os.listdir(f'{out}/texts'): os.remove(f'{out}/texts/{f}')

def cat(n):
    l = n.lower()
    if 'sahifat sajjadiyyah' in l: return 'sahifa'
    if re.search(r'ziarat|ziyarat|izne dukhool|mashhad', l): return 'ziyarat'
    if 'ramadhan' in l or 'qadr' in l or 'sahar' in l or 'iftetah' in l or 'wida' == l.split()[-1] or l.startswith('dua wida') or 'last 10 nights' in l: return 'ramadhan'
    if 'rajab' in l or "mab'ath" in l or 'umm dawood' in l: return 'rajab'
    if 'shabaan' in l or 'shabaniya' in l: return 'shaban'
    if re.search(r'zilhajj|arafah|ghadeer|ghadir|mubahila|zilqad|dahwul', l): return 'dhulhijjah'
    if 'muharram' in l or 'eid' in l or 'safar' in l: return 'muharram_eid'
    if re.search(r'saturday|sunday|monday|tuesday|wednesday|thursday|friday', l): return 'week'
    if re.search(r'salaat|salat|subh|dhuhr|asr|maghrib|isha|qunoot|sajdah|adhan|iqamah|ruku|tashahhud|qiyam|wudhu|namaz|ghufayla|wahshat|tayyar|ayat ul-kursi|ayat ush|ayat ul-mulk', l): return 'salaat'
    if re.search(r'waking|bed|washroom|clothes|mirror|combing|meals|shoes|leaving home|evening|lights|sleeping|dawn|quran|cemetary|talqeen', l): return 'daily'
    return 'famous'

index = []
for d in data['duas']:
    rows = []
    for r in d['rows']:
        row = {}
        for k, s in (('n','show_id'),('a','arabic'),('t','transliteration'),('e','translation'),('i','instruction'),('h','title')):
            v = (r.get(s) or '').strip()
            if v: row[k] = v
        if row: rows.append(row)
    if not rows: continue
    did = int(d['id'])
    json.dump({'id': did, 'name': d['name'], 'rows': rows}, open(f'{out}/texts/{did}.json','w',encoding='utf-8'), ensure_ascii=False, separators=(',',':'))
    first = next((r['a'] for r in rows if 'a' in r and len(r['a']) > 12), '')
    index.append({'id': did, 'name': d['name'], 'category': cat(d['name']), 'lines': len(rows), 'opening': first[:80]})
json.dump({'source':'Ahlul Bayt Treasures v'+data['metadata']['version']+' (MIT) - github.com/KazTronics/AhlulBayt_Treasures', 'items': index}, open(f'{out}/index.json','w',encoding='utf-8'), ensure_ascii=False, indent=0)
from collections import Counter
print(len(index), Counter(i['category'] for i in index))
