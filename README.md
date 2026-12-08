# alpenghpages

Source for [modernmod.net](https://modernmod.net) — a Jekyll site built by
GitHub Pages.

## Navigation

Four sections, defined once in `_config.yml` and rendered at the top of every
page by `_layouts/default.html`:

| Section  | Folder      | URL         |
|----------|-------------|-------------|
| Home     | *(root)*    | `/`         |
| Building | `building/` | `/building/`|
| Health   | `health/`   | `/health/`  |
| Misc     | `misc/`     | `/misc/`    |

Each folder has an `index.md` that lists everything published inside it —
including subfolders — automatically. You never hand-maintain a list.

## Adding a page

**Easiest — use the helper:**

```sh
./tools/publish.sh ~/my-notes/topic.md health "Topic title"
```

That copies the file into `health/`, adds front matter if it has none,
commits, and pushes. GitHub Pages rebuilds in about 30–60 seconds.

Pass `--raw` to copy a file through verbatim (for HTML you want to keep
exactly as written, or for data/binary files).

**Or just copy files in yourself:**

```sh
cp mynotes.md building/
git add building/mynotes.md && git commit -m "add" && git push
```

A Markdown file with no front matter still works — GitHub Pages has
`jekyll-optional-front-matter` enabled, and `_config.yml` forces
`layout: default` on everything in the section folders, so the navigation
appears on it regardless.

Add a `title:` in front matter and the section listing shows that title
instead of the URL.

## Adding a section

1. `mkdir news/` and copy an existing `index.md` into it, changing the
   `title`, the `permalink`, and the `section=` in the include.
2. Add to `navigation:` in `_config.yml`:
   ```yaml
   - title: News
     url: /news/
   ```
3. Add a matching `defaults` scope so files in it get the layout.

## Checking a build

```sh
gh api repos/alpentrekr/alpenghpages/pages/builds -q '.[0] | .status, .commit'
```

A failed build leaves the previously working site live, so a bad push is not
outage-level risky.

## Layout

```
_config.yml            nav, plugins, defaults, markdown settings
_layouts/default.html  the page shell — holds the navigation
_includes/
  head-custom.html     nav + listing CSS, feed link
  section-list.html    renders a folder's contents
building/index.md      section landing pages (auto-listing)
health/index.md
misc/index.md
_posts/                dated blog posts
tools/publish.sh       copy + commit + push helper
```