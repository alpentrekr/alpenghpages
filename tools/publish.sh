#!/usr/bin/env bash
#
# publish.sh — drop a file into a site section and push it live.
#
#   ./tools/publish.sh <file> <section> [title] [--raw]
#
#   section : building | health | misc   (must match a folder + nav entry)
#   title   : optional; defaults to the filename
#   --raw   : copy through verbatim, no front matter, no layout
#
# Examples:
#   ./tools/publish.sh ~/notes/ladder.md   health "Ladder strategy"
#   ./tools/publish.sh ./snippet.html      building "Widget snippet"
#   ./tools/publish.sh ./data.csv          misc --raw
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

usage() { sed -n '3,17p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

[ $# -ge 2 ] || usage

SRC="$1"; SECTION="$2"; TITLE=""
RAW=0
shift 2
for arg in "$@"; do
  case "$arg" in
    --raw) RAW=1 ;;
    *)     [ -z "$TITLE" ] && TITLE="$arg" ;;
  esac
done

[ -f "$SRC" ] || { echo "error: no such file: $SRC" >&2; exit 1; }

# --- validate the section against the nav in _config.yml -------------------
if ! grep -qE "url: /${SECTION}/" _config.yml; then
  echo "error: '$SECTION' is not a nav section in _config.yml" >&2
  echo "       add it under 'navigation:' first, then re-run." >&2
  exit 1
fi

# --- sync check: warn if origin has moved ahead ----------------------------
# Read-only. This never fetches into the working tree, rebases, merges or
# resets anything — it only tells you the remote diverged and stops.
if git rev-parse --git-dir >/dev/null 2>&1 && git remote get-url origin >/dev/null 2>&1; then
  if ! git fetch -q origin 2>/dev/null; then
    echo "warning: could not reach origin — sync check skipped" >&2
  else
    BEHIND="$(git rev-list --count HEAD..origin/main 2>/dev/null || echo 0)"
    AHEAD="$(git rev-list --count origin/main..HEAD 2>/dev/null || echo 0)"

    if [ "$BEHIND" -gt 0 ]; then
      echo "refusing to publish: origin/main is $BEHIND commit(s) ahead of this clone." >&2
      echo "Nothing was written or committed. Reconcile first, then re-run:" >&2
      echo "    git -C '$REPO_ROOT' pull --rebase origin main" >&2
      echo "On the remote but not here:" >&2
      git log --oneline HEAD..origin/main | sed 's/^/    /' >&2
      exit 1
    fi

    if [ "$AHEAD" -gt 0 ]; then
      echo "note: $AHEAD local commit(s) not yet on origin/main — they will be pushed too." >&2
    fi
  fi
fi

[ -d "$SECTION" ] || mkdir -p "$SECTION"

EXT="${SRC##*.}"
SRC_NAME="$(basename "$SRC")"
BASE="${SRC_NAME%.*}"

slugify() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g'
}

# A file only picks up the site layout (and therefore the navigation) when
# Jekyll processes it as a page, which needs front matter. Full HTML documents
# are left alone unless --raw is passed — wrapping one nests a second <html>.
is_full_html() { grep -qiE '<!doctype html|<html[ >]' "$1" 2>/dev/null; }

case "$EXT" in
  md|markdown)
    # Title precedence: explicit arg > first "# heading" in the file > filename
    if [ -z "$TITLE" ]; then
      HEAD="$(grep -m1 -E '^#[[:space:]]+' "$SRC" | sed -E 's/^#[[:space:]]+//' | tr -d '\r')"
      TITLE="${HEAD:-$BASE}"
    fi
    DEST="$SECTION/$(slugify "$TITLE").md"
    if head -1 "$SRC" | grep -q '^---[[:space:]]*$'; then
      cp "$SRC" "$DEST"                       # source already has front matter
    else
      { printf -- '---\ntitle: "%s"\ndescription: "%s"\n---\n\n' "$TITLE" "$TITLE"; cat "$SRC"; } > "$DEST"
    fi
    ;;
  html|htm)
    if [ "$RAW" = "1" ] || is_full_html "$SRC"; then
      DEST="$SECTION/$SRC_NAME"; cp "$SRC" "$DEST"
    else
      [ -n "$TITLE" ] || TITLE="$BASE"
      DEST="$SECTION/$(slugify "$TITLE").html"
      { printf -- '---\nlayout: default\ntitle: "%s"\n---\n' "$TITLE"; cat "$SRC"; } > "$DEST"
    fi
    ;;
  *)
    # csv, pdf, images, txt, code... copied through verbatim
    DEST="$SECTION/$SRC_NAME"; cp "$SRC" "$DEST"
    ;;
esac

echo "wrote -> $DEST"

git add "$DEST"
git commit -q -m "Add $(basename "$DEST") to $SECTION"
git push -q || { echo; echo "push failed — commit is local, run 'git push' yourself" >&2; exit 1; }

echo "pushed. Pages rebuilds in ~30-60s."
echo "watch: gh api repos/alpentrekr/alpenghpages/pages/builds -q '.[0].status'"