#!/usr/bin/env python3
"""把 lib/l10n/parts/*.json 合并成 ARB，再运行 flutter gen-l10n。

每个功能一个片段文件，避免并行开发时改同一个 ARB：
  { "key": { "zh": "简体", "zh_Hant": "繁體", "en": "English", "placeholders": { "n": { "type": "int" } } } }
"""
import glob
import json
import os
import subprocess
import sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
parts = sorted(glob.glob(os.path.join(root, 'lib', 'l10n', 'parts', '*.json')))
locales = {'zh': {}, 'zh_Hant': {}, 'en': {}}
meta = {}
owner = {}
for path in parts:
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    for key, entry in data.items():
        if key in owner:
            sys.exit(f'duplicate key {key!r} in {os.path.basename(path)} (already in {owner[key]})')
        owner[key] = os.path.basename(path)
        zh = entry['zh']
        locales['zh'][key] = zh
        locales['zh_Hant'][key] = entry.get('zh_Hant', zh)
        locales['en'][key] = entry.get('en', zh)
        m = {k: entry[k] for k in ('placeholders', 'description') if k in entry}
        meta[key] = m

for loc, strings in locales.items():
    out = {'@@locale': loc}
    for key in sorted(strings):
        out[key] = strings[key]
        if loc == 'zh' and meta[key]:
            out['@' + key] = meta[key]
    with open(os.path.join(root, 'lib', 'l10n', f'app_{loc}.arb'), 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=2)
        f.write('\n')

if '--no-gen' not in sys.argv:
    subprocess.run(['flutter', 'gen-l10n'], cwd=root, check=True)
print(f'{len(locales["zh"])} keys from {len(parts)} parts')
