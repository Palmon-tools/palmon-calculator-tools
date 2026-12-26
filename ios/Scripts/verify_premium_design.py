#!/usr/bin/env python3
"""Static check of the design bundle, appearance localization and Xcode resource wiring."""
from pathlib import Path
import re
import struct
root = Path(__file__).resolve().parents[2]
app = root / 'ios/App'
art = app / 'DesignArt'
for name in ('technology', 'buildings', 'achievements'):
    data = (art / (name + '.png')).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', name
    w, h = struct.unpack('>II', data[16:24])
    assert w == h == 192 and len(data) < 150_000, name
pbx = (root / 'ios/PalmonTools.xcodeproj/project.pbxproj').read_text()
assert 'path = DesignArt;' in pbx
assert re.search(r'PBXResourcesBuildPhase;[^\n]*A00000000000000000000040', pbx)
# Build and marketing versions are validated centrally by verify_release.py.
for language in ('en', 'de', 'ja', 'ko', 'zh-Hans', 'zh-Hant', 'th'):
    text = (app / 'Resources' / (language + '.lproj') / 'Localizable.strings').read_text()
    for key in ('Appearance', 'System appearance', 'Daylight', 'Midnight'):
        assert len(re.findall(r'^"' + key + r'"\s*=', text, re.M)) == 1, (language, key)
print('PASS: 3 bundled illustrations, 7 appearance localizations, Xcode resource wiring')

resources = app / 'ResourceArt'
expected = {'gold', 'lumber', 'steel', 'electricity', 'pharaoh-coin', 'mastery-sigil', 'triumph-badge', 'electric-totem', 'earth-totem', 'fire-totem', 'water-totem'}
assert {p.stem for p in resources.glob('*.png')} == expected
for name in expected:
    data = (resources / (name + '.png')).read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    assert struct.unpack('>II', data[16:24]) == (96, 96)
assert 'path = ResourceArt;' in pbx
assert re.search(r'PBXResourcesBuildPhase;[^\n]*A00000000000000000000042', pbx)
print(f'PASS: {len(expected)} resource artwork files and Xcode bundle wiring')

# Source-level regression guard. Actual scrolling must still be verified on iOS.
home = (app / 'PalmonToolsApp.swift').read_text().split('private struct HomeView: View {', 1)[1].split('private struct ToolArtwork:', 1)[0]
assert 'LazyVGrid' not in home
assert 'AnyLayout(VStackLayout' in home and 'AnyLayout(HStackLayout' in home
assert '.padding(.bottom, 88)' in home
assert 'showAllResources.toggle()' in home and 'withAnimation' not in home
assert 'home.achievements' in home
print('PASS: eager dashboard layout, scrollable end clearance and unanimated disclosure source checks')
