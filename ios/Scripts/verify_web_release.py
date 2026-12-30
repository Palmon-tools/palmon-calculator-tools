#!/usr/bin/env python3
"""Check staged or final legal-page navigation; never certify legal content or deploy."""
import argparse
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
LEGAL = ('privacy.html', 'impressum.html')
BASE = ('index.html', 'support.html', 'privacy.html')
TOOLS = ('techtrees_calculator.html', 'buildings_calculator.html', 'fates_calculator.html')
DRAFT_MARKERS = (
    'prüfentwurf', 'datenschutz (entwurf)', 'entwurf zur technischen prüfung',
    'nicht zur live-veröffentlichung freigegeben',
    'noch nicht zur öffentlichen verwendung freigegeben',
    'privacy — draft', 'private review draft', 'technical review draft',
    'not approved for live publication', 'not approved for publication',
    'address in private release draft', 'anschrift im privaten freigabeentwurf',
)

class InvalidRelease(ValueError):
    pass

def require(condition, message):
    if not condition:
        raise InvalidRelease(message)

class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.links = []
        self.ids = set()
        self.robots = set()
        self.parts = []
        self.feed(path.read_text(encoding='utf-8'))

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if 'id' in a:
            self.ids.add(a['id'])
        if tag in ('a', 'link', 'img'):
            self.links.append(a.get('href') or a.get('src'))
        if tag == 'meta' and a.get('name', '').lower() in ('robots', 'googlebot'):
            self.robots.update(re.split(r'[,\s]+', (a.get('content') or '').lower()))

    def handle_data(self, data):
        self.parts.append(data)

    @property
    def draft_marker(self):
        text = ' '.join(' '.join(self.parts).lower().split())
        return any(marker in text for marker in DRAFT_MARKERS)

    @property
    def draft_signal(self):
        return self.draft_marker or bool(self.robots & {'noindex', 'nofollow', 'none'})

    def targets(self):
        return {urlsplit(link).path for link in self.links if link and not urlsplit(link).scheme}

def verify(root, mode='auto'):
    paths = list(BASE)
    if (root / 'impressum.html').is_file():
        paths.append('impressum.html')
    pages = {}
    for path in paths:
        require((root/path).is_file(), f'Missing {path}')
        pages[path] = Page(root/path)

    actual = 'draft' if pages['privacy.html'].draft_signal else 'release'
    if mode != 'auto':
        require(actual == mode, f'Expected {mode} legal pages, found {actual}')
    if actual == 'release':
        require('impressum.html' in pages, 'Final release requires impressum.html')

    for path in LEGAL:
        if path not in pages:
            continue
        page = pages[path]
        if actual == 'draft':
            require(page.draft_marker and {'noindex','nofollow'} <= page.robots,
                    f'{path}: draft requires both a visible notice and noindex,nofollow')
        else:
            require(not page.draft_signal, f'{path}: remove draft notices and robots restrictions before release')
            document = ' '.join(page.parts)
            require(not re.search(r'\b(?:TODO|TBD|PLACEHOLDER)\b|\[(?:Adresse|Anschrift|address|insert|einfügen)[^\]]*\]', document, re.I),
                    f'{path}: unresolved placeholder')
            require({'de','en'} <= page.ids, f'{path}: final DE/EN anchors missing')

    for path, page in pages.items():
        for link in page.links:
            require(bool(link), f'{path}: empty link')
            url = urlsplit(link)
            if url.scheme:
                require(url.scheme in ('mailto','https'), f'{path}: unsupported URL {link}')
            elif url.netloc:
                raise InvalidRelease(f'{path}: protocol-relative URL {link}')
            elif url.path:
                target = unquote(url.path)
                require((root/target).is_file(), f'{path}: missing link target {link}')
                if url.fragment and target in pages:
                    require(unquote(url.fragment) in pages[target].ids, f'{path}: missing anchor {link}')
            elif url.fragment:
                require(unquote(url.fragment) in page.ids, f'{path}: missing anchor {link}')

    required = set(TOOLS + ('support.html','privacy.html'))
    if 'impressum.html' in pages:
        required.add('impressum.html')
        for path, page in pages.items():
            require(set(LEGAL) - {path} <= page.targets(), f'{path}: missing legal navigation')
    require(required <= pages['index.html'].targets(), 'Home: missing calculator/support/legal links')
    for asset, signature in (('assets/mascot.webp', b'RIFF'), ('assets/favicon.png', b'\x89PNG\r\n\x1a\n')):
        require((root/asset).is_file() and (root/asset).read_bytes().startswith(signature), f'Invalid asset {asset}')
    js = (root/'help_content.js').read_text(encoding='utf-8')
    for target in ('index.html','support.html','privacy.html') + (('impressum.html',) if 'impressum.html' in pages else ()):
        require(f"href='{target}'" in js or f'href="{target}"' in js, f'Calculator navigation: missing {target}')
    return actual

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--mode', choices=('auto','draft','release'), default='auto',
                        help='auto accepts consistent draft or final pages; release rejects drafts')
    parser.add_argument('--root', type=Path, default=ROOT, help='local checkout or test fixture')
    args = parser.parse_args()
    try:
        actual = verify(args.root.resolve(), args.mode)
    except (InvalidRelease, OSError, UnicodeError) as error:
        print(f'FAIL: {error}', file=sys.stderr)
        return 1
    print(f'PASS [{actual}]: legal-page navigation, local links, mascot assets and calculator navigation')
    if actual == 'draft':
        print('DRAFT ONLY — not ready for deployment or App Store submission.')
    else:
        print('Final-page structure validated; legal approval and live HTTPS checks remain separate.')
    return 0

if __name__ == '__main__':
    sys.exit(main())
