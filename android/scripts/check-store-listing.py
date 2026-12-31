#!/usr/bin/env python3
"""Check all seven draft store listings against field-length limits."""
from pathlib import Path
import sys
files=Path(__file__).resolve().parents[2]/'docs/android/play-store'
languages=['DE','EN','JA','KO','TH','ZH-HANS','ZH-HANT']
for lang in languages:
    p=files/f'STORE_LISTING_{lang}.txt'
    blocks=p.read_text(encoding='utf-8').strip().split('\n\n',2)
    if len(blocks)!=3:
        sys.exit(f'{p}: expected name, short description, full description')
    fields=[b.split('\n',1)[1].strip() for b in blocks]
    limits=[30,80,4000]
    for f,limit in zip(fields,limits):
        if not 0<len(f)<=limit:
            sys.exit(f'{p}: field has {len(f)} chars, maximum {limit}')
    print(f'{lang}: '+', '.join(f'{len(f)}/{l}' for f,l in zip(fields,limits)))
print('PASS: 7 store listings fit Play field limits; linguistic and policy review remains.')
