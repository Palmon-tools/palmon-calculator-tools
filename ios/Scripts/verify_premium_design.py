#!/usr/bin/env python3
"""Static check of the design bundle, appearance localization and Xcode resource wiring."""
from pathlib import Path
import re
import json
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

# WCAG-style luminance calculation for opaque custom foreground/background pairs.
# This is a palette regression guard, not a rendered contrast or accessibility audit.
# Exact Build 25 RGB pairs must survive the move to named asset colors.
expected_palette = {
    'canvas': ('PalmonCanvas', 0xF2F5F5, 0x091C2A),
    'surface': ('PalmonSurface', 0xFFFFFF, 0x142C3B),
    'inset': ('PalmonInset', 0xE8F0F0, 0x203D4C),
    'ink': ('PalmonInk', 0x152D3E, 0xF4F7F9),
    'muted': ('PalmonMuted', 0x495C67, 0xB8CCD7),
    'line': ('PalmonLine', 0xC5D4D9, 0x375364),
    'accent': ('PalmonAccent', 0x007A70, 0x74E4C9),
    'amber': ('PalmonAmber', 0x9B5900, 0xFFC47B),
    'gold': ('PalmonGold', 0x895D00, 0xF5D17A),
    'violet': ('PalmonViolet', 0x7450A3, 0xD6B2FF),
    'blue': ('PalmonBlue', 0x286D94, 0x91CEFF),
    'success': ('PalmonSuccess', 0x166534, 0x86EFAC),
}
presentation = (app / 'CatalogPresentation.swift').read_text()
palette = {}
def color_rgb(entry):
    assert entry['idiom'] == 'universal' and entry['color']['color-space'] == 'srgb'
    c = entry['color']['components']
    assert float(c['alpha']) == 1
    return sum(round(float(c[ch]) * 255) << shift for ch, shift in
               (('red', 16), ('green', 8), ('blue', 0)))
for name, (asset, light, dark) in expected_palette.items():
    assert f'static let {name} = Color("{asset}", bundle: .main)' in presentation
    entries = json.loads((app / 'Assets.xcassets' / (asset + '.colorset') / 'Contents.json').read_text())['colors']
    assert len(entries) == 2
    normal = [e for e in entries if 'appearances' not in e]
    night = [e for e in entries if e.get('appearances') == [{'appearance': 'luminosity', 'value': 'dark'}]]
    assert len(normal) == len(night) == 1, asset
    palette[name] = (color_rgb(normal[0]), color_rgb(night[0]))
    assert palette[name] == (light, dark), asset
source = (app / 'PalmonToolsApp.swift').read_text()
assert source.count('@AppStorage(AppAppearance.preferenceKey)') == 1
assert source.count('@Binding var appearance: String') == 2
assert 'ProfileTabs(manager: manager, languagePreference: $languagePreference, appearance: $appearance)' in source
assert 'SettingsView(manager: manager, languagePreference: $languagePreference, appearance: $appearance)' in source
assert '.preferredColorScheme((AppAppearance(rawValue: appearance) ?? .system).scheme)' in source
assert 'case .system: nil; case .light: .light; case .dark: .dark' in presentation
assert 'set: { appearance = $0 }' in source
assert '.id(appearance)' not in source
assert 'UIColor { traits in' not in presentation
assert 'UIUserInterfaceStyle' not in pbx
print('PASS: single persisted appearance control, root scheme preference and 12 exact adaptive color assets (source only).')
def luminance(rgb):
    channels = [((rgb >> shift) & 255) / 255 for shift in (16, 8, 0)]
    linear = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in channels]
    return sum(v * w for v, w in zip(linear, (.2126, .7152, .0722)))
checks = []
for mode in (0, 1):
    for fg in ('ink', 'muted', 'accent', 'amber', 'gold', 'violet', 'blue', 'success'):
        for bg in ('canvas', 'surface', 'inset'):
            hi, lo = sorted((luminance(palette[fg][mode]), luminance(palette[bg][mode])), reverse=True)
            ratio = (hi + .05) / (lo + .05)
            assert ratio >= 4.5, (mode, fg, bg, ratio)
            checks.append(ratio)
print(f'PASS: {len(checks)} opaque palette contrast pairs >= 4.5:1 (minimum {min(checks):.2f}:1)')

presentation = (app / 'CatalogPresentation.swift').read_text()
assert 'struct AdaptiveValueRow' in presentation and 'dynamicTypeSize.isAccessibilitySize' in presentation
assert 'struct ResourceBreakdownRow' in presentation
for filename in ('TechnologyCalculatorView.swift', 'BuildingCalculatorView.swift'):
    source = (app / filename).read_text()
    assert 'ResourceBreakdownRow(key: key, raw: raw, net: net)' in source
    assert '.accessibilityHint(Text("Tap to show exact ' in source
assert '.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)' in (app / 'FateCalculatorView.swift').read_text()
assert '.frame(minHeight: 44)' in home
assert '.frame(minWidth: 44, minHeight: 44)' in (app / 'ProfileManagement.swift').read_text()
print('PASS: accessibility layout, exact-value announcements and control-size source guards')
