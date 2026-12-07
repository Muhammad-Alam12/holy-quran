"""Completeness check of every dua / ziyarat against its Mafatih al-Jinan page.

For each text with `src_ur_page` (mafatih.duas.co), the page is cut into
sections at its rubric rows. Our Arabic (normalised words) is aligned with the
page's sections it touches (difflib on words). Reported per text:
  ours   share of our words found on the page
  page   share of the touched sections' words found in our text
  missing_lines  page lines inside the touched sections with < 40% of their
                 words in our text (a missing sentence, paragraph or ending).
Writes tool/urdu/completeness.json; prints the texts below the thresholds.
Run from the repo root.
"""
import difflib
import json
import sys

sys.path.insert(0, 'tool/urdu')
from mdc_exact import MDC, norm  # noqa: E402


def sections(rows):
    out, cur = [], []
    for r in rows:
        if r.get('a'):
            cur.append(r)
        elif cur and r.get('i') and len(r['i']) > 40:
            out.append(cur)
            cur = []
    if cur:
        out.append(cur)
    return out


def check(our_rows, page_rows):
    ours = [w for r in our_rows for w in norm(r['a']).split()]
    secs = sections(page_rows)
    words, owner = [], []
    for si, sec in enumerate(secs):
        for li, r in enumerate(sec):
            for w in norm(r['a']).split():
                words.append(w)
                owner.append((si, li))
    sm = difflib.SequenceMatcher(None, ours, words, autojunk=False)
    hit = [False] * len(words)
    matched = 0
    for b in sm.get_matching_blocks():
        if b.size >= 2:
            matched += b.size
            for k in range(b.b, b.b + b.size):
                hit[k] = True
    touched = sorted({owner[k][0] for k in range(len(words)) if hit[k]})
    # a section counts as touched only if a fair share of it matched
    per = {}
    for k, (si, li) in enumerate(owner):
        per.setdefault(si, [0, 0])
        per[si][0] += 1
        per[si][1] += hit[k]
    touched = [s for s in touched if per[s][1] >= max(4, 0.25 * per[s][0])]
    tot = sum(per[s][0] for s in touched)
    got = sum(per[s][1] for s in touched)
    lines = {}
    for k, (si, li) in enumerate(owner):
        if si in touched:
            lines.setdefault((si, li), [0, 0])
            lines[(si, li)][0] += 1
            lines[(si, li)][1] += hit[k]
    missing = [secs[si][li]['a'] for (si, li), (n, h) in sorted(lines.items())
               if n >= 3 and h / n < 0.4]
    return {
        'ours': round(matched / max(1, len(ours)), 3),
        'page': round(got / max(1, tot), 3),
        'missing_lines': missing,
    }


def main():
    mdc = json.load(open(MDC))
    idx = json.load(open('assets/duas/index.json'))['items']
    res = {}
    for it in idx:
        slug = (it.get('src_ur_page') or '').rstrip('/').split('/')[-1]
        if slug not in mdc:
            continue
        t = json.load(open(f"assets/duas/texts/{it['id']}.json"))
        rows = [r for r in t['rows'] if r.get('a')]
        res[it['id']] = dict(name=it['name'], slug=slug, **check(rows, mdc[slug]['rows']))
    json.dump(res, open('tool/urdu/completeness.json', 'w'), ensure_ascii=False, indent=1)
    flagged = {k: v for k, v in res.items() if v['missing_lines']}
    print(len(res), 'checked;', len(flagged), 'with page lines missing')
    for k, v in sorted(flagged.items(), key=lambda x: -len(x[1]['missing_lines'])):
        print(k, v['name'], v['slug'], 'ours', v['ours'], 'page', v['page'],
              'missing', len(v['missing_lines']))


if __name__ == '__main__':
    main()


def gaps(our_rows, page_rows):
    """Page lines missing from our text that sit between two page lines our
    text does have (internal gaps), with the index of our row they follow."""
    ours, own = [], []
    for oi, r in enumerate(our_rows):
        for w in norm(r['a']).split():
            ours.append(w)
            own.append(oi)
    pl = [r for r in page_rows if r.get('a')]
    words, owner = [], []
    for li, r in enumerate(pl):
        for w in norm(r['a']).split():
            words.append(w)
            owner.append(li)
    sm = difflib.SequenceMatcher(None, ours, words, autojunk=False)
    hit = [None] * len(words)
    for b in sm.get_matching_blocks():
        if b.size >= 2:
            for k in range(b.size):
                hit[b.b + k] = own[b.a + k]
    per = {}
    for k, li in enumerate(owner):
        per.setdefault(li, []).append(hit[k])
    have = [li for li, hs in per.items() if sum(h is not None for h in hs) / len(hs) >= 0.6]
    if not have:
        return []
    lo, hi = min(have), max(have)
    out, last_our = [], None
    for li in range(lo, hi + 1):
        hs = per.get(li, [])
        got = [h for h in hs if h is not None]
        if len(got) / max(1, len(hs)) >= 0.4:
            last_our = max(got)
        elif len(hs) >= 2:
            out.append((last_our, pl[li]))
    return out
