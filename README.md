# MammaMia — A minimal responsive refresh of the Pizzeria Mamma Mia website

*Same content, same workflow — the existing site simply becomes readable on any screen.*

---

## What this project does

The original site at [pizzeria-mammamia.de](https://www.pizzeria-mammamia.de/) is a
static site generated around 2010 with "web to date 7.0": ISO-8859-1 encoded pages,
table-based layout, unreadable on a phone. This project re-dresses that very content
as a **responsive, fully static site** — just files, no server, no database, no
runtime to install — while the owner keeps working exactly as before: edit in
web to date, run one script, upload the result.

The core of the project is one PowerShell script:

| Script | Purpose |
|--------|---------|
| `build-site.ps1` | Reads the old site's files (any copy on disk, e.g. a backup), extracts all content and builds the new site in `new-site/` |

Two scripts give the pizzeria owner double-click comfort (the normal,
non-technical workflow — see LEGGIMI.md):

| Script | Purpose |
|--------|---------|
| `aggiorna-sito.ps1` | Friendly front end to `build-site.ps1`: reads `aggiorna-sito.config.txt`, rebuilds the site, shows `FATTO!` or `ERRORE` and waits for a keypress |
| `mostra-sito.ps1` | Friendly front end to `serve-site.ps1`: shows the built site in the browser with Italian messages; closing the window stops the server |
| `make-shortcuts.ps1` | One-time setup: asks for the paths, writes `aggiorna-sito.config.txt` and creates the desktop shortcuts "Aggiorna sito Mamma Mia" (rebuild) and "Mostra sito Mamma Mia" (local preview; closing its window stops the server) |

All remaining scripts are optional helpers for debugging and development:

| Script | Purpose |
|--------|---------|
| `download-original.ps1` | Mirrors the old site's pages locally (8 pages, images, CSS/JS, PDF downloads) into `original-site/` — only needed when no copy of the old site is on disk |
| `serve-site.ps1` | Serves the built site at `http://localhost:8080` to test it in the browser; without `-Dir` it serves the `destinazione` from `aggiorna-sito.config.txt` (development only) |
| `stop-site.ps1` | Stops a running (or stalled) `serve-site.ps1` instance and frees the port (development only) |

`build-site.ps1` works **without Node.js, Python or any other tool**: it uses
only standard PowerShell — Windows PowerShell 5.1 (preinstalled on every
Windows machine) or PowerShell 7 (`pwsh`) on Linux/macOS.

## How it works

```
original-site/          build-site.ps1           new-site/
(old site)      ───►    (content extraction)  ───►  (new site)
                        + site-template/
                          (responsive front-end)
```

1. The script reads the old site's HTML pages (ISO-8859-1/CP1252 encoded).
2. It extracts the menu, prices, descriptions, **allergen and additive codes**
   (e.g. `(2bci)`), opening hours, the allergen legend, contact details
   and images.
3. Everything is written into `data.json`, and the responsive front-end is
   copied from `site-template/`.
4. The result in `new-site/` can be uploaded to any static web space.

The extraction details — in particular the logic that distinguishes real
allergen/additive code groups (letters a–n and digits 1–10) from Italian or
German words that happen to sit in parentheses, like "piccanti" or
"ohne Tomaten" — are documented directly in the comments of
[`build-site.ps1`](build-site.ps1).

## Repository structure

```
├── build-site.ps1        # The builder (pure-ASCII PowerShell, zero dependencies)
├── aggiorna-sito.ps1     # End-user front end of the builder (update shortcut)
├── mostra-sito.ps1       # End-user front end of the test server (preview shortcut)
├── make-shortcuts.ps1    # One-time setup of the desktop shortcuts + config
├── site-template/        # The new site's "clothing": index.html, styles.css, app.js
├── original-site/        # The old site's pages (builder input — gitignored)
├── new-site/             # Output: the site ready to publish (gitignored)
├── LEGGIMI.md            # Simple Italian instructions for non-technical users
├── download-original.ps1 # Optional: mirror of the old site (development)
├── serve-site.ps1        # Optional: local test server (development)
├── stop-site.ps1         # Optional: stops the test server (development)
└── mammamia-poc/         # Original Node.js prototype (reference only, gitignored)
```

`original-site/` and `new-site/` are not tracked in git: the former is input
that every user already has on disk (or recreates with `download-original.ps1`),
the latter is regenerated output.

## Quick start

```powershell
# (only if you don't already have a copy of the old site)
powershell -NoProfile -ExecutionPolicy Bypass -File download-original.ps1

# build new-site/ from original-site/
powershell -NoProfile -ExecutionPolicy Bypass -File build-site.ps1

# or: use a copy of the old site located somewhere else
powershell -NoProfile -ExecutionPolicy Bypass -File build-site.ps1 -SourceDir "D:\backup\old-website"
```

`-SourceDir` accepts an absolute path or one relative to the script's
location; `-OutDirName` renames the output directory (default `new-site`).

For the complete, plain-language walkthrough (in Italian, written for
non-technical users) see [`LEGGIMI.md`](LEGGIMI.md).

## Testing locally

```powershell
# serve new-site/ at http://localhost:8080
powershell -NoProfile -ExecutionPolicy Bypass -File serve-site.ps1

# stop it again (also works when the server got stalled)
powershell -NoProfile -ExecutionPolicy Bypass -File stop-site.ps1
```

`serve-site.ps1` itself stays independent of `aggiorna-sito.config.txt`;
the config is only read by the two Italian front ends
(`aggiorna-sito.ps1`, `mostra-sito.ps1`). The "Mostra sito Mamma Mia"
desktop shortcut runs `mostra-sito.ps1`, which passes the configured
folder via `-Dir`: closing its window (or Ctrl+C) stops the server;
a hard window close may leave a stale PID file, which
`stop-site.ps1` cleans up.

Opening `index.html` directly from the file manager is **not** enough:
browsers block loading `data.json` from local files (`file://`). The
server must run. While it does, the socket belongs to "System" (PID 4)
because `HttpListener` works through http.sys — that is normal, and
the reason `stop-site.ps1` checks the port with an HTTP probe instead
of just looking at the socket owner.

## Features

- **Zero dependencies**: standard PowerShell only (Windows PowerShell 5.1
  or cross-platform PowerShell 7)
- **Pure-ASCII scripts**: special characters (ä, ö, ü, ß, €, –) are built
  from character codes, so the files never depend on file encoding
- **Faithful extraction**: the output is verified identical (automated
  `data.json` comparison) to that of the Node.js prototype
- **Allergen codes**: German a–n / 1–10 codes (e.g. `(g)` = gluten) are
  extracted, validated and rendered as interactive badges with tooltips
  linking to the legend
- **Responsive output**: mobile-friendly layout, tabbed menu navigation,
  photo banner/slideshow, pure-CSS tooltips
- **Easy updates**: when the menu changes, re-run the two scripts and
  re-upload `new-site/`

## Requirements

- Windows 7 or later (PowerShell 5.1 is included in Windows 10/11), **or**
  Linux/macOS with PowerShell 7 (`pwsh`) installed
- For `download-original.ps1`: an internet connection
- To publish: any static web space

On Linux/macOS the scripts are run with
`pwsh -NoProfile -File download-original.ps1` and
`pwsh -NoProfile -File build-site.ps1`. The windows-1252 encoding of the
old pages is handled automatically (with an ISO-8859-1 fallback), and no
backslash path assumptions remain, so the mirror and the build behave
identically on all platforms.

## License and usage

Built for the reconstruction of the Pizzeria Mamma Mia website. The content
(menu, texts, images) belongs to the pizzeria; the code is designed to be
handed over and used without any infrastructure.

This project is provided **"as is"**, without any warranty or support
obligation. It was made for free, as a favour for friends — take it, use it,
change it as you like.
