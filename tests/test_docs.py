"""Check local Markdown links and heading fragments without network requests."""

import re
import unittest
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]


def headings(path):
    for line in path.read_text().splitlines():
        if re.match(r"^#{1,6} ", line):
            title = line.lstrip("# ").lower()
            yield re.sub(r"[^\w -]", "", title).replace(" ", "-")


class DocumentationTests(unittest.TestCase):
    def test_local_links(self):
        for page in [ROOT / "README.md", *ROOT.glob("docs/**/*.md")]:
            for link in re.findall(r"\]\(([^)]+)\)", page.read_text()):
                url = urlsplit(link)
                if url.scheme or url.netloc:
                    continue
                with self.subTest(page=page.name, link=link):
                    target = page.parent / unquote(url.path) if url.path else page
                    self.assertTrue(target.exists(), f"Missing {target}")
                    if url.fragment:
                        self.assertIn(unquote(url.fragment), set(headings(target)))
