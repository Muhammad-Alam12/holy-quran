"""SHA-256 of every Arabic religious-text field in the bundled assets.

Usage: python3 tool/l10n/arabic_hashes.py > out.json
Fields: Quran verse `text` and surah `name`; dua rows `a`; dua index
`name_ar`/`opening`; Nahj paragraphs `a`, titles `ta`; Kafi `a`, `i`, `ta`;
masumeen `name_ar`; tasbeeh Arabic lives in Dart and is covered by the test.
"""
import glob, hashlib, json, os, sys

ARABIC_KEYS = {'a', 'name_ar', 'ta', 'text', 'i_ar', 'opening'}


def walk(obj, path, out, parent_key=None):
    if isinstance(obj, dict):
        for k, v in obj.items():
            walk(v, f'{path}.{k}', out, k)
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            walk(v, f'{path}[{i}]', out, parent_key)
    elif isinstance(obj, str):
        key = parent_key
        arabic = key in ARABIC_KEYS or (key == 'name' and '/quran/' in path) \
            or (key == 'i' and 'kafi' in path)
        if arabic:
            out.append(f'{path}\t{obj}')


def main(root='assets'):
    files = {}
    total = 0
    for f in sorted(glob.glob(f'{root}/**/*.json', recursive=True)):
        rows = []
        walk(json.load(open(f, encoding='utf-8')), '', rows)
        if rows:
            h = hashlib.sha256('\n'.join(rows).encode()).hexdigest()
            files[os.path.relpath(f, root)] = {'fields': len(rows), 'sha256': h}
            total += len(rows)
    json.dump({'files': files, 'fields': total}, sys.stdout, indent=1, sort_keys=True)


if __name__ == '__main__':
    main(*sys.argv[1:])
