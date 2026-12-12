#!/usr/bin/env bash
#
# fetch.sh — pull a file straight out of another GitHub repo and publish it.
#
#   ./tools/fetch.sh <owner>/<repo>/<path> <section> [title] [--raw] [--ref BRANCH]
#
# Downloads the file with the GitHub API (no clone, no working tree needed)
# and hands it to publish.sh, which places it in the section folder and pushes.
#
# Examples:
#   ./tools/fetch.sh alpentrekr/notes/ldl.md health
#   ./tools/fetch.sh acme/private-repo/docs/guide.md building --ref docs
#   ./tools/fetch.sh acme/private-repo/assets/data.csv misc --raw
#
# Requires a token that can read the SOURCE repo. If it cannot, the API
# returns 404 (GitHub hides private repos rather than saying "forbidden").
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() { sed -n '3,17p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

[ $# -ge 2 ] || usage

SLUGPATH="$1"; SECTION="$2"
TITLE=""; RAW=0; REF=""
shift 2
while [ $# -gt 0 ]; do
  case "$1" in
    --raw) RAW=1 ;;
    --ref) REF="$2"; shift ;;
    --ref=*) REF="${1#--ref=}" ;;
    *)     [ -z "$TITLE" ] && TITLE="$1" ;;
  esac
  shift
done

# --- split owner/repo/path --------------------------------------------------
IFS='/' read -r OWNER REPO REST <<< "$SLUGPATH"
[ -n "${OWNER:-}" ] && [ -n "${REPO:-}" ] && [ -n "${REST:-}" ] || {
  echo "error: expected <owner>/<repo>/<path/to/file>" >&2; exit 1; }

API="repos/$OWNER/$REPO/contents/$REST"
[ -n "$REF" ] && API="$API?ref=$REF"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/fetch.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

echo "fetching $OWNER/$REPO/$REST ${REF:+@ $REF}"
if ! gh api "$API" -H "Accept: application/vnd.github.raw" > "$WORK/body" 2>"$WORK/err"; then
  echo "error: could not read that file." >&2
  sed 's/^/  /' "$WORK/err" >&2
  cat >&2 <<'HINT'

  Most likely the token cannot see this repo. Fine-grained tokens are
  scoped: widen it to "All repositories" (read is enough), or grant it
  access to the source repo specifically.
HINT
  exit 1
fi

# keep a sane filename so publish.sh can pick a title/extension
LOCAL="$WORK/$(basename "$REST")"
mv "$WORK/body" "$LOCAL"

if [ "$RAW" = "1" ]; then
  "$HERE/publish.sh" "$LOCAL" "$SECTION" ${TITLE:+"$TITLE"} --raw
else
  "$HERE/publish.sh" "$LOCAL" "$SECTION" ${TITLE:+"$TITLE"}
fi