"""Check dictionary key consistency, duplicates and literal Android UI labels."""
import pathlib, re, sys
root=pathlib.Path(sys.argv[1])
source=(root/'android/app/src/main/java/com/palmontools/app/MainActivity.java').read_text()
literal=set(re.findall(r'\btr\("([^"]+)"\)', source))
reference=None
for locale in ('en','de','ja','ko','th','zh-Hans','zh-Hant'):
    content=(root/f'ios/App/Resources/{locale}.lproj/Localizable.strings').read_text()
    keys=re.findall(r'^\s*"((?:\\.|[^"\\])*)"\s*=\s*"((?:\\.|[^"\\])*)"\s*;',content,re.M)
    mapping=dict(keys)
    assert len(mapping)==len(keys), f'{locale}: duplicate keys'
    assert all(mapping.values()), f'{locale}: empty translation'
    assert not literal-mapping.keys(), f'{locale}: missing UI keys {literal-mapping.keys()}'
    if reference is None: reference=mapping.keys()
    assert mapping.keys()==reference, f'{locale}: dictionary mismatch'
print(f'PASS: seven dictionaries, {len(reference)} common keys, {len(literal)} literal Android UI labels each; no duplicate or empty keys.')
