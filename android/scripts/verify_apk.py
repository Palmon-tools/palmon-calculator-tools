"""Verify final package payload against the checkout (not a device smoke test)."""
from pathlib import Path
import sys, zipfile, hashlib
root=Path(sys.argv[1])
apk=Path(sys.argv[2])
with zipfile.ZipFile(apk) as z:
    assert z.testzip() is None, "corrupt ZIP entry"
    names=set(z.namelist())
    assert {'AndroidManifest.xml','classes.dex'} <= names
    entries=['techtrees_final.json','buildings_final.json','fates_final.json','translations.json','catalog_manifest.json']
    pairs=[(root/e,'assets/'+e) for e in entries]
    pairs.extend((p,'assets/localization/'+p.relative_to(root/'ios/App/Resources').as_posix()) for p in (root/'ios/App/Resources').glob('*.lproj/Localizable.strings'))
    for folder in ('tech_icons','building_icons','palmon_icons','help_screenshots'):
        pairs.extend((p,'assets/'+folder+'/'+p.name) for p in (root/folder).iterdir() if p.is_file() and p.suffix in ('.png','.jpg','.json'))
    for folder in ('ResourceArt','DesignArt'):
        pairs.extend((p,'assets/'+folder+'/'+p.name) for p in (root/'ios/App'/folder).iterdir() if p.is_file() and p.suffix in ('.png','.jpg'))
    for source,name in pairs:
        assert name in names, f'missing {name}'
        assert hashlib.sha256(z.read(name)).digest()==hashlib.sha256(source.read_bytes()).digest(),f'mismatch {name}'
    assert not any(n.lower().endswith(('.keystore','.jks','.p12')) for n in names)
    print(f'PASS: {len(pairs)} bundled files match the source checkout; ZIP integrity and signing-key exclusion.')
with apk.open('rb') as f:
    h=hashlib.sha256()
    for chunk in iter(lambda: f.read(1024*1024),b''): h.update(chunk)
print('APK SHA-256:',h.hexdigest())
