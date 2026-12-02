"""Downloads the Google Fonts used by the preview tools into .cache/fonts.

    python3 tools/fetch_fonts.py

Writes .cache/fonts/fonts.css (latin subset only) with local file URLs.
"""

import pathlib
import re
import urllib.request

FAMILIES = [
    "Rubik:wght@500;700;800;900",
    "Nunito:wght@600;700;800;900",
    "Bungee+Inline",
    "Kanit:wght@500;600;700;800",
]
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36"
OUT = pathlib.Path(__file__).resolve().parent.parent / ".cache" / "fonts"


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req) as r:
        return r.read()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    css_out = []
    for fam in FAMILIES:
        css = get(f"https://fonts.googleapis.com/css2?family={fam}&display=swap").decode()
        for comment, block in re.findall(r"/\* ([\w-]+) \*/\s*(@font-face \{.*?\})", css, re.S):
            if comment != "latin":
                continue
            url = re.search(r"url\((https://[^)]+)\)", block).group(1)
            name = re.search(r"font-family: '([^']+)'", block).group(1).replace(" ", "")
            weight = re.search(r"font-weight: (\d+)", block).group(1)
            path = OUT / f"{name}-{weight}.woff2"
            if not path.exists():
                path.write_bytes(get(url))
            css_out.append(block.replace(url, path.as_uri()))
    (OUT / "fonts.css").write_text("\n".join(css_out) + "\n")
    print(f"{len(css_out)} faces -> {OUT / 'fonts.css'}")


if __name__ == "__main__":
    main()
