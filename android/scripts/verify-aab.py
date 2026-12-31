#!/usr/bin/env python3
"""Check the bundle base module contents against Gradle's source asset selection.
Not a substitute for bundletool validate, signed-bundle checks or device tests.
"""
from pathlib import Path
import hashlib, sys, zipfile
root=Path(sys.argv[1])
aab=Path(sys.argv[2])
pairs=[(root/e,'base/assets/'+e) for e in ('techtrees_final.json','buildings_final.json','fates_final.json','translations.json','catalog_manifest.json')]
pairs.extend((p,'base/assets/localization/'+p.relative_to(root/'ios/App/Resources').as_posix()) for p in (root/'ios/App/Resources').rglob('*.strings'))
for folder in ('tech_icons','building_icons','palmon_icons','help_screenshots'):
    pairs.extend((p,'base/assets/'+folder+'/'+p.name) for p in (root/folder).iterdir() if p.is_file() and (p.suffix in ('.png','.jpg') or p.name=='topics.json'))
for folder in ('ResourceArt','DesignArt'):
    pairs.extend((p,'base/assets/'+folder+'/'+p.name) for p in (root/'ios/App'/folder).iterdir() if p.is_file() and (p.suffix in ('.png','.jpg') or p.name=='topics.json'))
with zipfile.ZipFile(aab) as z:
    assert z.testzip() is None, 'Corrupt bundle ZIP entry'
    names=set(z.namelist())
    for name in ('BundleConfig.pb','base/manifest/AndroidManifest.xml','base/dex/classes.dex'):
        assert name in names, f'Missing {name}'
    for source,name in pairs:
        assert name in names, f'Missing asset {name}'
        assert hashlib.sha256(z.read(name)).digest()==hashlib.sha256(source.read_bytes()).digest(), f'Mismatched asset {name}'
    assert not any(n.lower().endswith(('.keystore','.jks','.p12','.pkcs12')) for n in names), 'Private key storage found'
    libs=[n for n in names if n.endswith('.so')]
    assert not libs, f'Unexpected native libraries: {libs}'
print(f'PASS: {len(pairs)} AAB assets byte-matched; ZIP integrity, native-library and key-file exclusions.')
with aab.open('rb') as f:
    h=hashlib.sha256()
    for chunk in iter(lambda: f.read(1024*1024),b''): h.update(chunk)
print('AAB SHA-256:', h.hexdigest())
