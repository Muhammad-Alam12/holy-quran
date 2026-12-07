#!/usr/bin/env python3
"""v1.3.1: trims the English-only UI fonts (Inter, Roboto, Poppins) to the
Latin, punctuation and symbol ranges, keeping every OpenType layout
feature and the hinting. Fonts with a Reserved Font Name (Lato,
Merriweather) and every Arabic / Urdu / Quran font are never touched.

Proof of coverage: before writing, every code point that occurs anywhere in
the app's text (all bundled JSON/MD data under assets/ and every string in
lib/) and that the original font maps is checked to be mapped by the
subset too; the script aborts otherwise. Usage:
  python3 tool/fonts/subset_latin.py           # check + write
  python3 tool/fonts/subset_latin.py --check   # verify committed fonts
"""
import pathlib, sys, io
from fontTools.ttLib import TTFont
from fontTools import subset

root = pathlib.Path(__file__).resolve().parents[2]
FONTS = ['Inter-Regular', 'Inter-Bold', 'Roboto-Regular', 'Roboto-Bold',
         'Poppins-Regular', 'Poppins-Bold']
RANGES = [
    (0x0000, 0x036F),  # Basic Latin .. Latin Ext-B, IPA, modifiers, combining
    (0x1E00, 0x1EFF),  # Latin Extended Additional (transliteration marks)
    (0x2000, 0x2BFF),  # punctuation, super/subscripts, currency, letterlike,
                       # number forms, arrows, maths, technical, shapes
    (0x2C60, 0x2C7F), (0xA720, 0xA7FF),  # Latin Ext-C/-D
    (0xFB00, 0xFB06),  # Latin ligatures
    (0xFE00, 0xFE0F), (0xFFFC, 0xFFFD),
]


def app_codepoints():
    cps = set()
    for pattern in ('assets/**/*.json', 'assets/**/*.md', 'lib/**/*.dart'):
        for f in root.glob(pattern):
            cps.update(ord(ch) for ch in f.read_text(encoding='utf-8'))
    return cps


def wanted(cmap, used):
    keep = {cp for cp in cmap if any(a <= cp <= b for a, b in RANGES)}
    return keep | (used & set(cmap))


def main():
    check_only = '--check' in sys.argv
    used = app_codepoints()
    for name in FONTS:
        path = root / 'assets/fonts' / f'{name}.ttf'
        if check_only:
            cmap = set(TTFont(path).getBestCmap())
            latin = {c for c in used
                     if c >= 0x20 and (c <= 0x36F or 0x1E00 <= c <= 0x1EFF)}
            gap = latin - cmap
            print(f'{name}: {len(cmap)} code points; Latin used by the app '
                  f'not mapped: {sorted(hex(c) for c in gap) or "none"}')
            continue
        original = TTFont(path)
        cmap = set(original.getBestCmap())
        keep = wanted(cmap, used)
        opts = subset.Options()
        opts.layout_features = ['*']
        opts.name_IDs = ['*']
        opts.name_languages = ['*']
        opts.notdef_outline = True
        opts.glyph_names = False
        opts.hinting = True
        opts.legacy_kern = True
        font = TTFont(path)
        sub = subset.Subsetter(opts)
        sub.populate(unicodes=sorted(keep))
        sub.subset(font)
        buf = io.BytesIO()
        font.save(buf)
        new_cmap = set(TTFont(io.BytesIO(buf.getvalue())).getBestCmap())
        missing = (used & cmap) - new_cmap
        if missing:
            sys.exit(f'{name}: would lose {sorted(hex(c) for c in missing)}')
        before = path.stat().st_size
        path.write_bytes(buf.getvalue())
        print(f'{name}: {before} -> {len(buf.getvalue())} bytes, '
              f'{len(cmap)} -> {len(new_cmap)} code points, app text '
              f'covered: {len(used & cmap)} of {len(used & cmap)}')


if __name__ == '__main__':
    main()
