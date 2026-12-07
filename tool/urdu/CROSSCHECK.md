# Content cross-check (2026-12-04)

Arabic = share of the app's normalised Arabic (diacritics stripped, letter variants unified) found in the source page, window-trimmed. Urdu verbatim = app lines whose Urdu appears word-for-word on the cited page.

| Text | Mafatih Arabic | duas.org Arabic | fzic.org Arabic | Urdu verbatim vs cited page | Urdu status |
|---|---|---|---|---|---|
| Ziarat Ashura (#23) | 0.959 | 0.98 | 0.975 | Mafatih 72/74 | mixed 81/81 |
| Dua Kumayl (#8) | 0.996 | 0.995 | 0.992 | Mafatih 228/230 | verified 230/230 |
| Dua Tawassul (#9) | 0.98 | 0.975 | – (fzic page found was a different tawassul text) | Mafatih 92/94 | verified 94/94 |
| Ziarat Waritha (#15) | 0.987 | 0.989 | – | Mafatih 60/60 | verified 60/60 |
| Ziarat Jamia Kabeera (#21) | 0.999 | – | – | Mafatih 275/275 | verified 275/275 |
| Dua Ahad (#10) | 0.972 | 0.974 | 0.972 | Mafatih 59/61 | verified 61/61 |
| Hadith e Kisa (#16) | 0.945 | 1.0 | 0.947 | Mafatih 85/88 | mixed 92/92 |
| Dua 1 - Sahifat Sajjadiyyah (#203) | – | – | 0.997 | fzic 15/15 | verified 16/16 |
| Dua 20 - Sahifat Sajjadiyyah (#125) | 0.981 | 0.988 | 0.99 | Mafatih 173/175 | mixed 178/178 |
| Dua 45 - Sahifat Sajjadiyyah (#246) | – | 0.991 | 0.996 | fzic 28/28 | partial 37/48 |
| Nahj al-Balagha Sermon 1 | nahjulbalagha.app Arabic 0.996 (diffs are 'in some copies' notes) | – | – | Urdu 17/17 verbatim (Mufti Jafar Husain) | 17/17 human |

## Fixed
- Dua Tawassul: "يا أبا إبراهيم يا موسى بن جعفر" → "يا أبا الحسن يا موسى بن جعفر" (Mafatih and duas.org agree); Urdu now Mafatih (Najafi).
- Dua Ahad: the rubric "ثم يمكنك أن تضرب فخذك الأيمن…" was stored as a recited Arabic line; now an instruction row.
- Ziyarat Waritha: "فيا ليتني كنت معكم / فأفوز معكم" was duplicated after the full line (rows from duas.pro); removed (Mafatih and duas.org have it once).
- Nahj al-Balagha numbering: sermons 1-24 were out of order (app "Sermon 1" was Sermon 24) and all 480 sayings were numbered by position (app "Saying 1" was Saying 6). Items now take the number of their thaqalayn.net source and are sorted; a test guards it. Bookmarks saved on the old numbers will point to the new numbering.
- 45 fzic Urdu blocks started with the Bismillah translation although the Arabic line has no Bismillah; stripped.

## Recension differences (left as is, noted)
- Ziyarat Ashura: the app has the short reading "وبالبراءة ممن أسس أساس ذلك"; Mafatih (and duas.org, in brackets) add "ممن قاتلك ونصب لك الحرب… وأبرأ إلى الله وإلى رسوله". duas.org also has "السلام عليك يا خيرة الله وابن خيرته", which the Mafatih page lacks. The app also adds "الزهراء", "تعالى", "عليه السلام" and salawat in places.
- Hadith al-Kisa, Dua Ahad, Dua Tawassul, Dua Kumayl: differences are added Bismillah/salawat/"عليه السلام" only.
- Sahifa 20: app has "واستكثار الشر وإن قل من قولي وفعلي" (also on duas.org), not on the Mafatih page.

## Links
- 493 distinct source URLs in index.json (src_ref, src_ur_page, src_ur_fzic, meta.source_url): 471 return HTTP 200 (duas.pro, mafatih.duas.co, fzic.org and duas.org all return a real 404 for missing pages, so 200 is meaningful). The other 22 are en.wikishia.net pages, which time out from the build sandbox; a sample (Ziyarat al-Nahiya al-Muqaddasa) opened fine through a web fetch.
- 8 sampled thaqalayn.net Nahj paragraph URLs: all 200.
