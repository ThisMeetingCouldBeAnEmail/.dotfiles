#!/usr/bin/env bash
# Safari-style Firefox: copies chrome/ + user.js into the profile Firefox actually uses, and turns
# your bookmarks-toolbar links into the shortcut row of the start page (read from the profile,
# so personal URLs never end up in this repo). Takes effect the next time Firefox starts.
set -euo pipefail
cd "$(dirname "$0")"
PROFILE="${PROFILE:-}"   # or pass a profile folder: PROFILE=~/path bash firefox/install.sh
[ -n "$PROFILE" ] || for base in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
  [ -f "$base/installs.ini" ] || [ -f "$base/profiles.ini" ] || continue
  rel=$(grep -m1 '^Default=' "$base/installs.ini" 2>/dev/null | cut -d= -f2- || true)
  [ -n "$rel" ] || rel=$(awk -F= '/^\[Profile/{p=""} /^Path=/{p=$2} /^Default=1/{print p; exit}' "$base/profiles.ini")
  [ -n "$rel" ] && PROFILE="$base/$rel" && break
done
[ -n "${PROFILE:-}" ] && [ -d "$PROFILE" ] || { echo "firefox: no profile found, start Firefox once first"; exit 0; }

mkdir -p "$PROFILE/chrome"
cp chrome/userChrome.css chrome/userContent.css "$PROFILE/chrome/"
cp ../config/fastfetch/debian-swirl.png "$PROFILE/chrome/"
cp user.js "$PROFILE/user.js"

# shortcut row = bookmarks toolbar (read from a copy: Firefox may be running and holding the database)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp "$PROFILE/places.sqlite" "$tmp/" 2>/dev/null && { cp "$PROFILE/places.sqlite-wal" "$tmp/" 2>/dev/null || true; }
python3 - "$tmp/places.sqlite" >> "$PROFILE/user.js" <<'PY'
import json, sqlite3, sys, urllib.parse
try:
    rows = sqlite3.connect(sys.argv[1]).execute(
        "select b.title, p.url from moz_bookmarks b join moz_places p on p.id = b.fk "
        "where b.parent = (select id from moz_bookmarks where guid = 'toolbar_____') and b.type = 1 "
        "order by b.position limit 8").fetchall()
except Exception:
    rows = []
pins = []
for title, url in rows:
    u = urllib.parse.urlsplit(url)   # drop ad/tracking parameters (utm_*, gclid, …)
    track = ("utm_", "gad_", "gclid", "gbraid", "wbraid", "fbclid", "msclkid", "referrer", "ref")
    q = urllib.parse.urlencode([(k, v) for k, v in urllib.parse.parse_qsl(u.query) if not k.startswith(track)])
    url = urllib.parse.urlunsplit(u._replace(query=q))
    label = (title or u.hostname or url).split(" - ")[0].strip()
    if len(label) > 14: label = label.split()[0]
    pins.append({"url": url, "label": label})
if pins:
    print('user_pref("browser.newtabpage.pinned", %s);' % json.dumps(json.dumps(pins)))
PY
echo "firefox: theme installed in $(basename "$PROFILE") — restart Firefox to see it"
