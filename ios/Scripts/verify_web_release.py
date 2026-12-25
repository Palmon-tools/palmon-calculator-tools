#!/usr/bin/env python3
"""Static navigation/link checks for the release-prep web pages."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
root = Path(__file__).resolve().parents[2]
class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.meta = {}
        self.ids = set()
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if 'id' in a: self.ids.add(a['id'])
        if tag in ('a', 'link', 'img'):
            self.links.append(a.get('href') or a.get('src'))
        if tag == 'meta' and 'name' in a: self.meta[a['name']] = a.get('content')
pages = {}
for path in ('index.html', 'support.html', 'privacy.html'):
    page = pages[path] = Page()
    page.feed((root/path).read_text())
    for link in page.links:
        assert link, path
        url = urlsplit(link)
        if url.scheme: assert url.scheme == 'mailto', link
        elif url.path: assert (root/url.path).is_file(), link
        elif url.fragment: assert url.fragment in page.ids, link
assert set(('techtrees_calculator.html','buildings_calculator.html','fates_calculator.html','support.html','privacy.html')) <= set(pages['index.html'].links)
assert pages['privacy.html'].meta['robots'] == 'noindex,nofollow'
assert 'Nicht zur Live-Veröffentlichung freigegeben' in (root/'privacy.html').read_text()
assert (root/'assets/mascot.webp').read_bytes()[:4] == b'RIFF'
assert (root/'assets/favicon.png').read_bytes()[:8] == b'\x89PNG\r\n\x1a\n'
js = (root/'help_content.js').read_text()
for target in ('index.html','support.html','privacy.html'):
    assert f"href='{target}'" in js
print('PASS: web release page links, mascot assets, draft banner, calculator navigation')
