#!/usr/bin/env python3
"""Regression tests for the publication gate with synthetic pages only."""
import tempfile
import unittest
from pathlib import Path
from verify_web_release import InvalidRelease, verify

class WebReleaseTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root/'assets').mkdir()
        (self.root/'assets/mascot.webp').write_bytes(b'RIFF')
        (self.root/'assets/favicon.png').write_bytes(b'\x89PNG\r\n\x1a\n')
        for tool in ('techtrees_calculator.html','buildings_calculator.html','fates_calculator.html'):
            (self.root/tool).write_text('test fixture')

    def make(self, draft, imprint=True):
        targets = ['support.html','privacy.html'] + (['impressum.html'] if imprint else [])
        nav = ''.join(f'<a href="{t}">test</a>' for t in targets)
        for t in ('index.html','support.html'):
            home = ''.join(f'<a href="{tool}">test</a>' for tool in ('techtrees_calculator.html','buildings_calculator.html','fates_calculator.html')) if t=='index.html' else ''
            (self.root/t).write_text(nav+home)
        for p in ('privacy.html','impressum.html'):
            if p=='impressum.html' and not imprint:
                (self.root/p).unlink(missing_ok=True)
                continue
            markers = '<meta name="robots" content="noindex,nofollow"><p>Private review draft</p>' if draft else ''
            (self.root/p).write_text(markers+nav+'<section id="de">synthetic</section><section id="en">synthetic</section>')
        (self.root/'help_content.js').write_text('\n'.join(f"link.href='{t}';" for t in ['index.html']+targets))

    def test_existing_draft_without_impressum(self):
        self.make(True, False)
        self.assertEqual(verify(self.root), 'draft')
    def test_draft_with_impressum(self):
        self.make(True)
        self.assertEqual(verify(self.root, 'draft'), 'draft')
    def test_final_passes_default_and_release_gate(self):
        self.make(False)
        self.assertEqual(verify(self.root), 'release')
        self.assertEqual(verify(self.root, 'release'), 'release')
    def test_release_rejects_draft(self):
        self.make(True)
        with self.assertRaises(InvalidRelease): verify(self.root, 'release')
    def test_final_without_impressum_fails(self):
        self.make(False, False)
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_mixed_legal_states_fail(self):
        self.make(False)
        p=self.root/'impressum.html'
        p.write_text(p.read_text()+'<p>Private review draft</p>')
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_incomplete_draft_fails(self):
        self.make(True)
        p=self.root/'privacy.html'
        p.write_text(p.read_text().replace('noindex,nofollow','index,follow'))
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_final_noindex_fails(self):
        self.make(False)
        p=self.root/'privacy.html'
        p.write_text(p.read_text()+'<meta name="robots" content="noindex">')
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_final_placeholder_fails(self):
        self.make(False)
        p=self.root/'impressum.html'
        p.write_text(p.read_text()+'<p>[Address to insert]</p>')
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_broken_language_anchor_fails(self):
        self.make(False)
        p=self.root/'index.html'
        p.write_text(p.read_text().replace('privacy.html"', 'privacy.html#missing"'))
        with self.assertRaises(InvalidRelease): verify(self.root)
    def test_https_legal_reference_is_allowed(self):
        self.make(False)
        p=self.root/'privacy.html'
        p.write_text(p.read_text()+'<a href="https://example.org">test reference</a>')
        self.assertEqual(verify(self.root, 'release'), 'release')

if __name__ == '__main__':
    unittest.main()
