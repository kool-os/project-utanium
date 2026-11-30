#!/usr/bin/env python3
"""Generate Apache-style directory listings for a static GitHub Pages repo."""

import html
import os
import sys
from datetime import datetime, timezone
from urllib.parse import quote

site = os.path.abspath(sys.argv[1])


def human_size(size):
    value = float(size)
    for unit in ("B", "KiB", "MiB", "GiB"):
        if value < 1024 or unit == "GiB":
            return f"{value:.0f} {unit}" if unit == "B" else f"{value:.1f} {unit}"
        value /= 1024


def make_index(directory, dirs, files):
    relative = os.path.relpath(directory, site)
    url_path = "" if relative == "." else "/".join(quote(part) for part in relative.split(os.sep)) + "/"
    title_path = "/" + url_path
    rows = []

    if relative != ".":
        rows.append('<tr><td><a href="../">../</a></td><td></td><td>-</td></tr>')

    entries = [
        (name + "/", True, None, os.path.getmtime(os.path.join(directory, name)))
        for name in sorted(dirs, key=str.casefold)
    ]
    entries.extend(
        (
            name,
            False,
            os.path.getsize(os.path.join(directory, name)),
            os.path.getmtime(os.path.join(directory, name)),
        )
        for name in sorted(files, key=str.casefold)
        if name != "index.html"
    )
    for name, is_dir, size, modified in entries:
        href = quote(name, safe="/")
        label = html.escape(name)
        display_size = "-" if is_dir else human_size(size)
        display_date = datetime.fromtimestamp(modified, timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
        rows.append(
            f'<tr><td><a href="{href}">{label}</a></td><td>{display_date}</td><td>{display_size}</td></tr>'
        )

    page = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Index of {html.escape(title_path)}</title>
  <style>
    body {{ margin: 2rem; color: #222; font: 16px/1.5 system-ui, sans-serif; }}
    h1 {{ font-size: 1.6rem; font-weight: 600; }}
    table {{ border-collapse: collapse; min-width: min(48rem, 100%); }}
    th, td {{ padding: .35rem .8rem .35rem 0; text-align: left; }}
    th {{ border-bottom: 1px solid #aaa; }}
    td:last-child, th:last-child {{ text-align: right; }}
    a {{ color: #0759a5; text-decoration: none; }}
    a:hover {{ text-decoration: underline; }}
    footer {{ margin-top: 1rem; border-top: 1px solid #aaa; }}
  </style>
</head>
<body>
  <h1>Index of {html.escape(title_path)}</h1>
  <table>
    <thead><tr><th>Name</th><th>Last modified</th><th>Size</th></tr></thead>
    <tbody>{''.join(rows)}</tbody>
  </table>
  <footer>Utanium package repository</footer>
</body>
</html>
"""
    with open(os.path.join(directory, "index.html"), "w", encoding="utf-8") as out:
        out.write(page)


for root, dirs, files in os.walk(site):
    dirs.sort(key=str.casefold)
    make_index(root, dirs, files)
