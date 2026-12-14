#!/usr/bin/env bash
# copies ios.css into every obsidian vault and turns it on (dark mode, blue accent).
# reopen obsidian afterwards; if it's running it may write its old settings back.
set -euo pipefail
css="$(cd "$(dirname "$0")" && pwd)/ios.css"
for cfg in ~/.var/app/md.obsidian.Obsidian/config/obsidian/obsidian.json ~/.config/obsidian/obsidian.json; do
  [ -f "$cfg" ] || continue
  python3 - "$cfg" "$css" <<'PY'
import json, os, shutil, sys
cfg, css = sys.argv[1], sys.argv[2]
for v in json.load(open(cfg)).get("vaults", {}).values():
    d = os.path.join(v["path"], ".obsidian")
    if not os.path.isdir(d): continue
    os.makedirs(os.path.join(d, "snippets"), exist_ok=True)
    shutil.copy(css, os.path.join(d, "snippets", "ios.css"))
    p = os.path.join(d, "appearance.json")
    a = json.load(open(p)) if os.path.exists(p) else {}
    a["theme"] = "obsidian"
    a["accentColor"] = "#0a84ff"
    a["enabledCssSnippets"] = sorted(set(a.get("enabledCssSnippets", [])) | {"ios"})
    json.dump(a, open(p, "w"), indent=2)
    print(":: obsidian theme ->", v["path"])
PY
done
