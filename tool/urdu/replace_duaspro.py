"""Replace the remaining duas.pro Urdu (unattributed, machine-assisted, never
reviewed) with Urdu written for the app line by line from the Arabic
(tool/urdu/review_duaspro_lines.txt, `us: "hark"`), and turn rubric rows that
duas.pro stored as recited Arabic (instructions and headings it had rendered
into Arabic from English) into instruction / heading rows, as the rest of the
library stores them. Run from the repo root, then hark_apply.py.
"""
import json
import re

RUBRICS = {  # (text id, row index) -> kind
    (360, 363): 'i', (360, 378): 'i', (417, 26): 'h', (417, 32): 'h',
    (417, 41): 'h', (440, 0): 'i', (440, 4): 'i', (441, 133): 'i',
    (441, 455): 'i', (441, 468): 'i', (442, 6): 'i', (442, 13): 'i',
    (448, 6): 'i',
}
ARABIC_FIX = {  # stray Latin inside a recited line
    (230, 5): ('بِهِ MIN مَؤونَةِ', 'بِهِ مِنْ مَؤونَةِ'),
}


def main():
    lines = {}
    for l in open('tool/urdu/review_duaspro_lines.txt', encoding='utf-8'):
        l = l.rstrip('\n')
        if l.strip():
            tid, i, u = l.split('|', 2)
            lines[(int(tid), int(i))] = u.strip()
    ids = {k[0] for k in lines} | {k[0] for k in RUBRICS} | {k[0] for k in ARABIC_FIX}
    done = rub = 0
    for tid in sorted(ids):
        p = f'assets/duas/texts/{tid}.json'
        t = json.load(open(p))
        for i, r in enumerate(t['rows']):
            k = (tid, i)
            if k in ARABIC_FIX and ARABIC_FIX[k][0] in r.get('a', ''):
                r['a'] = r['a'].replace(*ARABIC_FIX[k])
            if k in RUBRICS and r.get('a'):
                text = re.sub(r'\s+', ' ', r.get('e', '')).strip()
                t['rows'][i] = {RUBRICS[k]: text}
                rub += 1
            elif k in lines and r.get('us') == 'duas.pro':
                r['u'], r['us'] = lines[k], 'hark'
                done += 1
        for r in t['rows']:  # numbered English from duas.pro ("37.O Possessor")
            if r.get('e'):
                r['e'] = re.sub(r'^\d+\.\s*', '', r['e'])
        with open(p, 'w', encoding='utf-8') as f:
            json.dump(t, f, ensure_ascii=False, separators=(',', ':'))
    print('replaced', done, 'rubric rows', rub)


if __name__ == '__main__':
    main()
