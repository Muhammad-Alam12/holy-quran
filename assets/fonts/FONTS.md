# Bundled fonts

All fonts are licensed under the SIL Open Font License 1.1; each family's
licence is in `OFL-<Family>.txt` next to it. Only the regular and bold
weights are bundled, to keep the APK small.

| Family | Files | Source | Use |
|---|---|---|---|
| Amiri Quran | AmiriQuran-Regular.ttf | google/fonts `ofl/amiriquran` | Quran (default) |
| Amiri | Amiri-Regular/Bold.ttf | google/fonts `ofl/amiri` | Arabic UI, duas; Quran option |
| Noto Naskh Arabic | NotoNaskhArabic.ttf (variable, wght) | google/fonts `ofl/notonaskharabic` | Urdu UI; Urdu and Quran option |
| Noto Nastaliq Urdu | NotoNastaliqUrdu.ttf (variable, wght) | google/fonts `ofl/notonastaliqurdu` | Urdu reading text (default) |
| Gulzar | Gulzar-Regular.ttf | google/fonts `ofl/gulzar` (only weight published) | Urdu option |
| Noto Sans Arabic | NotoSansArabic-Regular/Bold.ttf | google/fonts `ofl/notosansarabic` `NotoSansArabic[wdth,wght].ttf`, static instances wdth=100, wght=400/700 made with fontTools varLib.instancer | Urdu option |
| Scheherazade New | ScheherazadeNew-Regular.ttf | google/fonts `ofl/scheherazadenew` | Quran option |
| Roboto | Roboto-Regular/Bold.ttf | google/fonts `ofl/roboto` `Roboto[wdth,wght].ttf`, static instances wdth=100, wght=400/700 (fontTools) | English (default) |
| Inter | Inter-Regular/Bold.ttf | google/fonts `ofl/inter` `Inter[opsz,wght].ttf`, static instances opsz=14, wght=400/700 (fontTools) | English option |
| Poppins | Poppins-Regular/Bold.ttf | google/fonts `ofl/poppins` | English option |
| Lato | Lato-Regular/Bold.ttf | google/fonts `ofl/lato` (unmodified; Reserved Font Name "Lato") | English option |
| Merriweather | Merriweather-Regular/Bold.ttf | google/fonts `ofl/merriweather` at commit b848f42 (v2.002 static files, unmodified; Reserved Font Name "Merriweather"; the current upstream ships only a 4.6 MB variable font) | English option |

Static instances were made only from fonts without a Reserved Font Name
(Noto Sans Arabic, Roboto, Inter); fonts with a Reserved Font Name (Lato,
Merriweather, Scheherazade New, Amiri) are shipped exactly as published.

v1.3.1: Inter, Roboto and Poppins (no Reserved Font Name) were trimmed to the
Latin, punctuation and symbol ranges with `tool/fonts/subset_latin.py`
(fontTools subsetter, all OpenType layout features and hinting kept). The
script refuses to write a font that would lose any code point the app's
text uses. Lato and Merriweather (Reserved Font Names) and every Arabic,
Urdu and Quran font are unchanged.
