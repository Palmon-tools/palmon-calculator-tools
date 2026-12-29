#!/usr/bin/env python3
"""Check release-only assets and privacy declarations without Xcode.
Does not certify App Store compliance or asset ownership.
"""
import json
import plistlib
import re
import struct
from pathlib import Path

root = Path(__file__).resolve().parents[2]
app = root / 'ios/App'
project = (root / 'ios/PalmonTools.xcodeproj/project.pbxproj').read_text()
manifest = plistlib.loads((app / 'Resources/PrivacyInfo.xcprivacy').read_bytes())
assert manifest['NSPrivacyTracking'] is False
assert manifest['NSPrivacyTrackingDomains'] == []
assert manifest['NSPrivacyCollectedDataTypes'] == []
assert {entry['NSPrivacyAccessedAPIType']: set(entry['NSPrivacyAccessedAPITypeReasons'])
        for entry in manifest['NSPrivacyAccessedAPITypes']} == {
    'NSPrivacyAccessedAPICategoryUserDefaults': {'CA92.1'},
    'NSPrivacyAccessedAPICategoryFileTimestamp': {'C617.1', '3B52.1'},
}
iconset = app / 'Assets.xcassets/AppIcon.appiconset'
data = json.loads((iconset / 'Contents.json').read_text())
assert len(data['images']) == 1
entry = data['images'][0]
assert entry['idiom'] == 'universal' and entry['size'] == '1024x1024'
png = (iconset / entry['filename']).read_bytes()
assert png[:8] == b'\x89PNG\r\n\x1a\n'
width, height, bits, color = struct.unpack('>IIBB', png[16:26])
assert (width, height, bits, color) == (1024, 1024, 8, 2), 'App icon must be opaque RGB'
assert project.count('ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;') == 2
assert project.count('CURRENT_PROJECT_VERSION = 24;') == 2
source_info = plistlib.loads((app / 'Info.plist').read_bytes())
assert source_info == {
    'ITSAppUsesNonExemptEncryption': False,
    'UIApplicationSceneManifest': {
        'UIApplicationSupportsMultipleScenes': False,
        'UISceneConfigurations': {},
    },
}, 'Expected explicit single-scene plist; retain normal iPad multitasking support'
assert project.count('INFOPLIST_FILE = App/Info.plist;') == 2
assert project.count('INFOPLIST_KEY_UIApplicationSceneManifest_Generation = NO;') == 2
assert 'INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;' not in project
assert project.count('TARGETED_DEVICE_FAMILY = "1,2";') == 2
assert project.count('"INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad" = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";') == 2
assert 'UIRequiresFullScreen' not in source_info and 'INFOPLIST_KEY_UIRequiresFullScreen' not in project
print('PASS: explicit single-scene source configuration; iPhone/iPad and all iPad orientations retained.')
assert project.count('MARKETING_VERSION = 1.0.0;') == 2
assert 'path = Assets.xcassets;' in project and 'path = PrivacyInfo.xcprivacy;' in project
phase = re.search(r'PBXResourcesBuildPhase;[^\n]*', project).group(0)
assert all(s in phase for s in ('A00000000000000000000044','A00000000000000000000046'))
for lang in ('de','en','ja','ko','zh-Hans','zh-Hant','th'):
    strings = (app / f'Resources/{lang}.lproj/Localizable.strings').read_text()
    assert re.search(r'^"This preview does not use a game account, analytics or a backend\."\s*=\s*"[^"\n]*GitHub[^"\n]*";', strings,re.M), lang
ids = re.findall(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);', project)
assert ids == ["com.palmontools.app", "com.palmontools.app"]
assert "mailto:kontakt.yutiforge@gmail.com" in (app / "PalmonToolsApp.swift").read_text()
swift = (app / 'PalmonToolsApp.swift').read_text()
assert 'legalURL("privacy.html")' in swift and 'legalURL("impressum.html")' in swift
assert 'https://palmon-tools.github.io/palmon-calculator-tools/' in swift
for lang in ('de','en','ja','ko','zh-Hans','zh-Hant','th'):
    strings = (app / f'Resources/{lang}.lproj/Localizable.strings').read_text()
    for key in ('Legal information','Legal notice','Legal texts are available in German and English. Internet connection required.'):
        assert len(re.findall(r'^"'+re.escape(key)+r'"\s*=\s*"[^"\n]+";', strings,re.M)) == 1, (lang,key)
print('PASS: native legal navigation and seven localized labels; live URL checks pending.')
print('PASS: original 1024px RGB app icon, privacy manifest, seven privacy descriptions, Xcode wiring and version.')
print("PASS: confirmed permanent bundle ID and support contact. Signing team still requires selection in Xcode.")
print('Release rights, Apple upload/processing, app privacy answers and device validation require separate review.')
