#!/usr/bin/env python3
"""Clean Calculus Made Easy HTML for the iOS app bundle."""

from __future__ import annotations

import json
import re
from pathlib import Path

SRC = Path("/tmp/cme")
OUT = Path("/workspace/CalculusMadeEasy/CalculusMadeEasy/Resources/Chapters")

CHAPTERS = [
    ("prologue", "prologue.html", "Prologue", "prologue"),
    ("chapter-01", "1.html", "To Deliver You From The Preliminary Terrors", "I"),
    ("chapter-02", "2.html", "On Different Degrees of Smallness", "II"),
    ("chapter-03", "3.html", "On Relative Growings", "III"),
    ("chapter-04", "4.html", "Simplest Cases", "IV"),
    ("chapter-05", "5.html", "Next Stage. What to do with Constants", "V"),
    ("chapter-06", "6.html", "Sums, Differences, Products and Quotients", "VI"),
    ("chapter-07", "7.html", "Successive Differentiation", "VII"),
    ("chapter-08", "8.html", "When Time Varies", "VIII"),
    ("chapter-09", "9.html", "Introducing a Useful Dodge", "IX"),
    ("chapter-10", "10.html", "Geometrical Meaning of Differentiation", "X"),
    ("chapter-11", "11.html", "Maxima and Minima", "XI"),
    ("chapter-12", "12.html", "Curvature of Curves", "XII"),
    ("chapter-13", "13.html", "Other Useful Dodges", "XIII"),
    ("chapter-14", "14.html", "On True Compound Interest and the Law of Organic Growth", "XIV (a)"),
    ("chapter-14b", "14b.html", "The Die-away Curve", "XIV (b)"),
    ("chapter-15", "15.html", "How to Deal with Sines and Cosines", "XV"),
    ("chapter-16", "16.html", "Partial Differentiation", "XVI"),
    ("chapter-17", "17.html", "Integration", "XVII"),
    ("chapter-18", "18.html", "Integrating as the Reverse of Differentiating", "XVIII"),
    ("chapter-19", "19.html", "On Finding Areas by Integrating", "XIX"),
    ("chapter-20", "20.html", "Dodges, Pitfalls, and Triumphs", "XX"),
    ("chapter-21", "21.html", "Finding Some Solutions", "XXI"),
    ("epilogue", "epilogue.html", "Epilogue and Apologue", "epilogue"),
    ("standard-forms", "table.html", "Table of Standard Forms", "tables"),
]

FILE_TO_ID = {src: cid for cid, src, _, _ in CHAPTERS}

WRAP_HEAD = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{title}</title>
<link rel="stylesheet" href="../KaTeX/katex.min.css">
<style>
:root {{ color-scheme: light dark; }}
html, body {{
  margin: 0;
  padding: 0;
  background: #f7f3ea;
  color: #1c1915;
  font: 18px/1.55 -apple-system, "Iowan Old Style", "Times New Roman", serif;
}}
@media (prefers-color-scheme: dark) {{
  html, body {{ background: #161411; color: #f3ece1; }}
  a {{ color: #8fd6b3; }}
  note, .callout, .chapter-nav {{ background: #241f1a; border-color: #3a332b; }}
  table, th, td {{ border-color: #4a433a; }}
  hr {{ border-color: #3a332b; }}
}}
body {{ padding: 12px 18px 96px; }}
h1 {{
  font-size: 1.7rem;
  line-height: 1.2;
  font-weight: 700;
  letter-spacing: -0.02em;
  margin: 8px 0 18px;
}}
h3 {{
  font-size: 1.15rem;
  margin: 1.6em 0 0.6em;
}}
p {{ margin: 0.85em 0; }}
a {{ color: #0b6e4f; text-decoration: underline; text-underline-offset: 2px; }}
img {{ max-width: 100%; height: auto; background: #fff; border-radius: 6px; }}
note {{
  display: block;
  font-size: 0.94em;
  line-height: 1.45;
  margin: 1em 0;
  padding: 10px 12px;
  border-left: 3px solid #0b6e4f;
  background: #efe8d8;
}}
table {{ border-collapse: collapse; width: 100%; font-size: 0.92em; margin: 1em 0; }}
th, td {{ border: 1px solid #cfc6b4; padding: 6px 8px; vertical-align: top; }}
hr {{ border: 0; border-top: 1px solid #d9d0be; margin: 1.6em 0; }}
.chapter-nav {{
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
  font-size: 0.95em;
  margin: 0 0 18px;
  padding: 10px 12px;
  background: #efe8d8;
  border-radius: 10px;
}}
.practice-banner {{
  margin-top: 28px;
  padding: 14px 16px;
  border-radius: 12px;
  background: #0b6e4f;
  color: #fff;
}}
.practice-banner a {{ color: #fff; font-weight: 600; }}
.toc-mini {{ font-size: 0.95em; }}
.toc-mini a {{ display: inline; }}
.rotatedFloralHeartBullet {{ display: none; }}
</style>
</head>
<body>
<div class="chapter-nav">
  <a href="cme://toc">Contents</a>
  <a href="cme://index">Index</a>
  <a href="cme://practice/{chapter_id}">Practice</a>
</div>
"""

WRAP_TAIL = """
<div class="practice-banner">
  <a href="cme://practice/{chapter_id}">Practice problems for this chapter, with answers and explanations →</a>
</div>
<script src="../KaTeX/katex.min.js"></script>
<script src="../KaTeX/auto-render.min.js"></script>
<script>
document.addEventListener("DOMContentLoaded", function() {{
  renderMathInElement(document.body, {{
    delimiters: [
      {{left: "$$", right: "$$", display: true}},
      {{left: "\\\\[", right: "\\\\]", display: true}},
      {{left: "\\\\begin{{align*}}", right: "\\\\end{{align*}}", display: true}},
      {{left: "\\\\begin{{align}}", right: "\\\\end{{align}}", display: true}},
      {{left: "\\\\begin{{gather*}}", right: "\\\\end{{gather*}}", display: true}},
      {{left: "\\\\begin{{gather}}", right: "\\\\end{{gather}}", display: true}},
      {{left: "\\\\begin{{gathered}}", right: "\\\\end{{gathered}}", display: true}},
      {{left: "$", right: "$", display: false}},
      {{left: "\\\\(", right: "\\\\)", display: false}}
    ],
    throwOnError: false
  }});
}});
</script>
</body>
</html>
"""

COMMERCIAL_RE = re.compile(
    r'<script type="text/javascript" src="https://payhip.com/payhip.js"></script>.*?(?=<hr>|<script src="j/jquery|<script async|$)',
    re.S,
)
SCRIPT_RE = re.compile(r"<script[\s\S]*?</script>", re.I)
LINK_CSS_RE = re.compile(r'<link rel="stylesheet"[^>]*>')
MATHJAX_STYLE_RE = re.compile(r"<style>\s*body\{counter-reset:h1[^}]*\}\s*</style>", re.S)
DOCTYPE_RE = re.compile(r"<!DOCTYPE html>|<meta charset=\"utf-8\">|<title>.*?</title>", re.I)


def map_href(href: str) -> str:
    if href.startswith("#") or href.startswith("cme://") or href.startswith("mailto:"):
        return href
    if href in ("/", "index.html"):
        return "cme://toc"
    m = re.match(r"([^#?]+)(?:#(.*))?", href)
    if not m:
        return href
    file, frag = m.group(1), m.group(2)
    cid = FILE_TO_ID.get(file)
    if not cid:
        return href
    return f"cme://chapter/{cid}" + (f"#{frag}" if frag else "")


def rewrite_links(html: str) -> str:
    def repl(m: re.Match) -> str:
        return f'href="{map_href(m.group(1))}"'

    html = re.sub(r'href="([^"]+)"', repl, html)
    html = html.replace('src="33283-t/images/', 'src="../Figures/')
    html = html.replace("<a name=", "<a id=")
    html = re.sub(r"<a id=\"([^\"]+)\"/>", r'<a id="\1"></a>', html)
    html = re.sub(r"<a id=\"([^\"]+)\">\s*(?=<img)", r'<a id="\1"></a>', html)
    return html


def strip_nav_and_chrome(html: str) -> str:
    html = COMMERCIAL_RE.sub("", html)
    html = SCRIPT_RE.sub("", html)
    html = LINK_CSS_RE.sub("", html)
    html = MATHJAX_STYLE_RE.sub("", html)
    html = re.sub(r"^<!DOCTYPE html>\s*", "", html)
    html = re.sub(r'<meta charset="utf-8">\s*', "", html)
    html = re.sub(r"<title>.*?</title>\s*", "", html)
    # drop next/main footer
    html = re.sub(r"<hr>\s*<a href=\"[^\"]+\">Next.*$", "", html, flags=re.S)
    html = re.sub(r"<h3>Get Complete Step-by-Step Solutions</h3>[\s\S]*?(?=<hr>|$)", "", html)
    html = html.replace('<p class="a rotatedFloralHeartBullet">', "")
    html = html.replace("<p class=\"a rotatedFloralHeartBullet\">", "")
    return html.strip()


def extract_body(html: str) -> str:
    html = strip_nav_and_chrome(html)
    # Keep answers in the chapter as a closed details element so the reader
    # can still consult the original key, while Practice has explanations.
    html = html.replace(
        '<h3 class="answers">Answers</h3>',
        '<details><summary><h3>Original answers (tap to reveal)</h3></summary>\n<div class="answers">',
    )
    html = html.replace("<p><h3 class=\"answers\">Answers</h3>",
                        '<details><summary><h3>Original answers (tap to reveal)</h3></summary>\n<div class="answers">')
    if "<div class=\"answers\">" in html and "</details>" not in html:
        html += "\n</div></details>\n"
    return rewrite_links(html)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    catalog = []
    for cid, src, title, number in CHAPTERS:
        raw = (SRC / src).read_text(encoding="utf-8", errors="replace")
        body = extract_body(raw)
        page = WRAP_HEAD.format(title=title, chapter_id=cid) + body + WRAP_TAIL.format(chapter_id=cid)
        (OUT / f"{cid}.html").write_text(page, encoding="utf-8")
        catalog.append({"id": cid, "sourceFile": src, "title": title, "number": number})
        print("wrote", cid, "bytes", len(page))
    Path("/workspace/CalculusMadeEasy/CalculusMadeEasy/Resources/chapters.json").write_text(
        json.dumps(catalog, indent=2), encoding="utf-8"
    )


if __name__ == "__main__":
    main()
