"""Builds assets/data/masum_content.json: duas, ziyarat and munajat of the
library grouped by the 14 Masumeen (Prophet, Lady Fatima, 12 Imams).

Only existing library texts (assets/duas/index.json) are used. An item is
assigned to a Masoom only with a stated basis:
  ziyarat  - the text is a ziyarah OF that Masoom (its title / Mafatih
             section; weekday ziyarat follow the existing meta.masum, which
             came from Mafatih al-Jinan's "ziyarat of the Infallibles on the
             days of the week"),
  narrated - the dua is from / taught by that Masoom per the text's sourced
             metadata (meta.attributed_to, verification "sourced") or the
             named book (Sahifa Sajjadiyya, Mafatih),
  about    - the text is recited for / about that Masoom (stated basis).
Metadata marked "partial" is not used as a basis unless a book is named.
Existing categories and collections are untouched (additional view only).

Usage: python3 tool/masumeen/build_masum_content.py
"""
import json, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
idx = {d['id']: d for d in json.load(open(os.path.join(ROOT, 'assets/duas/index.json')))['items']}

ORDER = ['prophet', 'fatima', 'ali', 'hasan', 'husayn', 'sajjad', 'baqir', 'sadiq', 'kazim', 'rida',
         'jawad', 'hadi', 'askari', 'mahdi']
# masumeen.json order (1-based) of each key, to link the detail page.
MASUMEEN_ORDER = {'prophet': 1, 'ali': 2, 'fatima': 3, 'hasan': 4, 'husayn': 5, 'sajjad': 6, 'baqir': 7,
                  'sadiq': 8, 'kazim': 9, 'rida': 10, 'jawad': 11, 'hadi': 12, 'askari': 13, 'mahdi': 14}

T_TITLE = "Ziyarah of this Masoom (title of the text)"
T_WEEK = "Mafatih al-Jinan: ziyarah of this Masoom on the days of the week"
T_BAQI = "Ziyarah of the Imams buried in al-Baqi (Imam al-Hasan, Imam al-Sajjad, Imam al-Baqir, Imam al-Sadiq)"
T_KAZ = "Ziyarah of the two Imams of Kazimayn (Imam al-Kazim and Imam al-Jawad)"
T_SAHIFA = "al-Sahifa al-Sajjadiyya: supplications of Imam Zayn al-Abidin (a)"


def meta_basis(i):
    """The text's own sourced attribution (exact data text, already
    translated in urdu_content)."""
    m = idx[i].get('meta') or {}
    assert m.get('attributed_to'), i
    return m['attributed_to']


A = {k: [] for k in ORDER}


def add(key, i, rel, basis, url=None):
    assert i in idx, i
    if any(x['id'] == i and x['relation'] == rel for x in A[key]):
        return
    e = {'id': i, 'relation': rel, 'basis': basis}
    m = idx[i].get('meta') or {}
    if rel == 'narrated' and basis == m.get('attributed_to') and m.get('source_book'):
        e['basis_book'] = m['source_book']
    if url:
        e['basis_url'] = url
    elif (idx[i].get('meta') or {}).get('source_url') and rel == 'narrated':
        e['basis_url'] = idx[i]['meta']['source_url']
    A[key].append(e)


# ---- ziyarat of each Masoom
for i in (114, 115):
    add('prophet', i, 'ziyarat', T_TITLE)
for i in (304, 320):
    add('prophet', i, 'ziyarat', T_WEEK)
for i in (121, 122, 454):
    add('fatima', i, 'ziyarat', T_TITLE)
add('ali', 108, 'ziyarat', "Ziyarah of Imam Ali (a), recited by Imam al-Sajjad (a) at his grave (Kamil al-Ziyarat; Misbah al-Mutahajjid)")
add('ali', 154, 'ziyarat', T_TITLE)
for i in (192, 193):
    add('ali', i, 'ziyarat', "Mafatih al-Jinan: ziyarah of Imam Ali (a) on the day of Ghadir")
add('ali', 306, 'ziyarat', T_WEEK)
add('hasan', 46, 'ziyarat', T_TITLE)
add('hasan', 308, 'ziyarat', T_WEEK)
for k in ('hasan', 'sajjad', 'baqir', 'sadiq'):
    add(k, 455, 'ziyarat', T_BAQI)
for i in (15, 23, 33, 34, 41, 42, 113, 128, 146, 417, 419, 420, 421, 422, 424):
    add('husayn', i, 'ziyarat', T_TITLE if i not in (15, 23, 41, 42, 113) else
        "Ziyarah of Imam al-Husayn (a) (Mafatih al-Jinan)")
for i in (43, 44, 364):
    add('sajjad', i, 'ziyarat', T_TITLE)
add('sajjad', 310, 'ziyarat', T_WEEK)
add('baqir', 123, 'ziyarat', T_TITLE)
add('sadiq', 116, 'ziyarat', T_TITLE)
add('kazim', 47, 'ziyarat', T_KAZ)
add('kazim', 312, 'ziyarat', T_WEEK)
for i in (117, 428, 429, 430, 431, 432, 433, 434):
    add('rida', i, 'ziyarat', T_TITLE)
add('jawad', 47, 'ziyarat', T_KAZ)
for i in (49, 50, 51, 52):
    add('jawad', i, 'ziyarat', T_TITLE)
add('hadi', 152, 'ziyarat', T_TITLE)
add('askari', 119, 'ziyarat', T_TITLE)
add('askari', 314, 'ziyarat', T_WEEK)
for i in (12, 459):
    add('mahdi', i, 'ziyarat', T_TITLE)
add('mahdi', 22, 'ziyarat', "Ziyarah of Imam al-Mahdi (aj), received in a letter (tawqi') from him (al-Ihtijaj)")
add('mahdi', 316, 'ziyarat', T_WEEK)

# ---- duas and munajat from / taught by each Masoom (sourced metadata)
for i in (20, 53, 112):
    add('prophet', i, 'narrated', meta_basis(i))
for i in (8, 11, 18, 107, 161, 356):
    add('ali', i, 'narrated', meta_basis(i))
for i in (129, 160):
    add('husayn', i, 'narrated', meta_basis(i))
for i in (109, 110, 111):
    add('sajjad', i, 'narrated', meta_basis(i))
for d in idx.values():
    if d['category'] == 'sahifa':
        add('sajjad', d['id'], 'narrated', T_SAHIFA)
for i in (13, 416):
    add('baqir', i, 'narrated', meta_basis(i))
add('baqir', 23, 'narrated', meta_basis(23))
for i in (10, 131, 149, 15, 113):
    add('sadiq', i, 'narrated', meta_basis(i))
add('hadi', 21, 'narrated', "Ziyarat al-Jami'a al-Kabira was issued by Imam Ali al-Hadi (a) to one of his companions at his request (en.wikishia.net)",
    "https://en.wikishia.net/view/Al-Ziyara_al-Jami%27a_al-Kabira")
add('hadi', 192, 'narrated', "Mafatih al-Jinan: the long ziyarah of Ghadir is narrated with reliable chains from Imam Ali al-Naqi al-Hadi (a)")
add('askari', 159, 'narrated', "Mafatih al-Jinan (a'mal of 3 Sha'ban): the order to recite it came through al-Qasim b. al-Ala al-Hamadani, agent of Imam al-Hasan al-Askari (a)")
for i in (4, 17):
    add('mahdi', i, 'narrated', meta_basis(i))
add('mahdi', 42, 'narrated', meta_basis(42))

# ---- recited for / about a Masoom
add('husayn', 159, 'about', "Mafatih al-Jinan: dua of 3 Sha'ban, the birthday of Imam al-Husayn (a)")
add('mahdi', 14, 'about', "Dua al-Nudba: lament for and call to Imam al-Mahdi (aj) (Mafatih al-Jinan)")
add('mahdi', 358, 'about', "Dua for Imam al-Mahdi (aj), 'Allahumma kun li-waliyyika' (Mafatih al-Jinan, 23rd night of Ramadan)")

for k, items in A.items():
    for e in items:
        assert e['basis'].strip(), (k, e)

out = {
    'note': ("Duas, ziyarat and munajat of the library by the 14 Masumeen. Additional view only: every text "
             "stays in its own section. relation: ziyarat (a ziyarah of this Masoom), narrated (from / taught "
             "by this Masoom), about (recited for this Masoom). basis: why the text is listed here."),
    'order': ORDER,
    'masumeen_order': MASUMEEN_ORDER,
    'items': A,
}
p = os.path.join(ROOT, 'assets/data/masum_content.json')
json.dump(out, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for k in ORDER:
    c = {r: sum(1 for e in A[k] if e['relation'] == r) for r in ('ziyarat', 'narrated', 'about')}
    print(k, c)
print('total', sum(len(v) for v in A.values()), 'distinct texts', len({e['id'] for v in A.values() for e in v}))
