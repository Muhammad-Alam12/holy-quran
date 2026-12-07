# Urdu (and Nahj al-Balagha) translation merge — Dec 2026

Scripts used to add **published, human** Urdu to the dua library and to label
provenance. Nothing here machine-translates; text is only copied from the
sources below and attached to our existing Arabic lines by aligning the Arabic.

Work dir layout expected by the scripts (paths are absolute in the scripts):
`/workspace/work/{holy-quran, mdc/pages, mdc/mdc.json, dorg/*.html, nba/db.json}`.

1. `parse_mafatih_duas_co.py` — parses the 697 pages listed in
   https://mafatih.duas.co/sitemap.xml (Arabic line + Urdu line, Mafatih al-Jinan,
   tr. Riaz Hussain Najafi / Niaz Hussain Naqvi / Muhammad Ali Fazil) into `mdc.json`.
2. `add_new.py` — adds 5 texts missing from the library (Arabic/translit/English
   from duas.org, cut to the span that matches the Mafatih text).
3. `match.py` — finds the Mafatih page holding each text (6-char shingles of
   normalised Arabic: diacritics stripped, letter variants unified).
4. `apply_urdu.py` + `align.py` — character-level alignment (difflib) of our Arabic
   lines to the Mafatih lines; a block is accepted only when its Arabic similarity is
   >= 0.85. Where Mafatih's line spans several of our lines those lines are joined
   (Arabic/translit/English text kept verbatim, joined with a space).
5. `fill_exact.py` — fills remaining lines whose normalised Arabic is identical to a
   Mafatih line (same translator), and Qur'an-verse lines from the bundled Urdu Qur'an.
6. `finalize.py`, `fix_names.py`, `meta.py` — `ur_status`, `src_ur`, `ur_rows`,
   `name_ur`/`section_ur`, `src_ref`, `same_as`.
7. `nahj_apply.py` — Nahj al-Balagha: paragraph alignment against nahjulbalagha.app
   data (English: Sayed Ali Reza; Urdu: Mufti Jafar Husain, else Zeeshan Haider Jawadi).

Field reference: see `assets/data/SOURCES.md` (section "Duas, ziyarat and library translations").

8. fzic.org pass (2026-12-04): `fetch1.py` (fetch + parse fzic.org library pages listed in its sitemap into Arabic/translit/English/Urdu blocks), `fz_match.py` (shingle match of lines still lacking Urdu), `fz_apply.py` / `fz_apply2.py` (same Arabic alignment, >=0.85/0.88 similarity, only fills rows with no Urdu; rows tagged `us: "fzic"`). Then re-run the status step with `fzic` counted as a published source.
