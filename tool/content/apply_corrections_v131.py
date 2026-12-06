#!/usr/bin/env python3
"""v1.3.1: applies the objective Arabic corrections from the content audit
(work/reports/content-corrections.json, copied to
test/fixtures/content_corrections_v131.json). Only `replace_substring`
items are applied; each old_text must occur exactly once in its row before
it is replaced. Missing-passage insertions are NOT applied (see
docs/v1.3.1/content-corrections-applied.md). Idempotent: an item whose
new_full_line is already present is reported as already applied."""
import json, pathlib, re, sys

root = pathlib.Path(__file__).resolve().parents[2]
spec = json.loads((root / 'test/fixtures/content_corrections_v131.json').read_text())
applied, skipped = [], []
for n, c in enumerate(spec['corrections']):
    if c['operation'] != 'replace_substring':
        skipped.append((n, c['file'], c['operation']))
        continue
    path = root / c['file']
    data = json.loads(path.read_text(encoding='utf-8'))
    m = re.fullmatch(r'\$\.rows\[(\d+)\]\.(\w+)', c['json_path'])
    row, key = int(m.group(1)), m.group(2)
    text = data['rows'][row][key]
    if text.count(c['old_text']) == 1:
        data['rows'][row][key] = text.replace(c['old_text'], c['new_text'])
        path.write_text(json.dumps(data, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        applied.append(n)
    elif c['old_text'] not in text and c['new_text'] in text:
        applied.append(n)  # already applied
    else:
        sys.exit(f'#{n} {c["file"]} {c["json_path"]}: old_text found {text.count(c["old_text"])} times; not applied')
print('applied', len(applied), 'skipped', skipped)
