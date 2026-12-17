#!/usr/bin/env python3
"""round-icons: give every app WhiteSur's macOS-style rounded-square icon.

WhiteSur already themes most apps. This finds the launchers it doesn't cover
(app menu, flatpak exports and ~/Desktop) and builds a matching icon for each:

  * already-rounded icons             -> kept as drawn, only sized like WhiteSur's
  * hard-cornered square icons         -> given WhiteSur's rounded corners
  * logos on a transparent background -> placed on a light tile (dark if the logo is light)

Every icon is drawn once at 1024px from the app's original icon, then saved as a
separately downscaled PNG for each size (16-512px), so nothing gets scaled on the fly.
They live in their own small theme, ~/.local/share/icons/RoundIcons, which the
WhiteSur themes are told to inherit from (WhiteSur's own icons still come first).

Generic names (drive-harddisk, audio-speakers...) and icons given as file paths get a
unique "rounded-<app>" name, set through a launcher override, so other icons such as
Dolphin's hard drives stay untouched.

Everything it changes is listed in ~/.local/share/round-icons/manifest.json.

  round-icons.py                 build and install (safe to re-run)
  round-icons.py --dry-run       only list what would change
  round-icons.py --undo          remove everything a previous run made
  round-icons.py --preview FILE  also write a contact sheet PNG of the results
"""
import argparse, configparser, glob, io, json, os, re, shutil, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageStat

H = os.path.expanduser("~")
ICONS = f"{H}/.local/share/icons"
THEME = "RoundIcons"
OUT = f"{ICONS}/{THEME}"
WHITESUR = ["WhiteSur", "WhiteSur-dark", "WhiteSur-light"]
STATE = f"{H}/.local/share/round-icons"
MANIFEST = f"{STATE}/manifest.json"
USER_APPS = f"{H}/.local/share/applications"
DESKTOP = subprocess.run(["xdg-user-dir", "DESKTOP"], capture_output=True, text=True).stdout.strip() or f"{H}/Desktop"

# Search order matches XDG: user launchers shadow system ones.
APP_DIRS = [USER_APPS, f"{H}/.local/share/flatpak/exports/share/applications",
            "/var/lib/flatpak/exports/share/applications",
            "/usr/local/share/applications", "/usr/share/applications"]
ICON_BASES = [ICONS, f"{H}/.icons", f"{H}/.local/share/flatpak/exports/share/icons",
              "/var/lib/flatpak/exports/share/icons", "/usr/local/share/icons", "/usr/share/icons"]

# WhiteSur geometry (its 64px icons: a 56px tile with a 13px corner radius), drawn at 1024.
MASTER = 1024
TILE = MASTER * 56 // 64            # 896
RADIUS = round(TILE * 13 / 56)      # 208
SIZES = [16, 22, 24, 32, 48, 64, 96, 128, 256, 512]
LOGO_FRACTION = 0.70                # logo size inside a tile, like WhiteSur's own app icons
LIGHT = ((250, 250, 250), (226, 226, 230))
DARK = ((62, 62, 66), (30, 30, 32))


# ---------- state ----------

def load_manifest():
    try:
        with open(MANIFEST) as f:
            m = json.load(f)
    except FileNotFoundError:
        m = {}
    for k, v in (("icons", {}), ("edited", {}), ("copied", []), ("inherits", {})):
        m.setdefault(k, v)
    return m


def save_manifest(m):
    os.makedirs(STATE, exist_ok=True)
    with open(MANIFEST, "w") as f:
        json.dump(m, f, indent=1, sort_keys=True)


# ---------- finding launchers and their original icons ----------

def read_entry(path):
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    cp.optionxform = str
    try:
        cp.read(path, encoding="utf-8")
    except Exception:
        return None
    return cp["Desktop Entry"] if "Desktop Entry" in cp else None


def launchers():
    """Visible app launchers (user copies shadow system ones), plus ~/Desktop files."""
    seen = {}
    for d in APP_DIRS:
        for f in sorted(glob.glob(f"{d}/*.desktop")):
            seen.setdefault(os.path.basename(f), f)
    found = list(seen.values())
    found += [f for f in sorted(glob.glob(f"{DESKTOP}/*.desktop")) if not os.path.islink(f)]
    for f in found:
        e = read_entry(f)
        if not e or e.get("Type", "Application") != "Application":
            continue
        if e.get("NoDisplay", "false").lower() == "true" or e.get("Hidden", "false").lower() == "true":
            continue
        if e.get("Icon", "").strip():
            yield f, e


def original_icon(path, entry, m):
    """The Icon= the launcher had before this script touched it."""
    if path in m["edited"]:
        return m["edited"][path]
    if path in m["copied"]:
        for d in APP_DIRS[1:]:
            orig = f"{d}/{os.path.basename(path)}"
            if os.path.exists(orig):
                e = read_entry(orig)
                if e and e.get("Icon"):
                    return e["Icon"].strip()
    return entry["Icon"].strip()


def whitesur_has(name, m):
    """True if WhiteSur itself ships this app icon (not one an older run of this script put there)."""
    if name in m["icons"]:
        return False
    return any(os.path.exists(f"{ICONS}/{t}/apps/{sub}/{name}{ext}")
               for t in WHITESUR for sub in ("scalable", "32", "22", "16") for ext in (".svg", ".png"))


def size_score(p):
    if p.endswith(".svg"):
        return 10**6
    m = re.search(r"/(\d+)x\d+/", p)
    if m:
        return int(m.group(1))
    try:
        return max(Image.open(p).size)
    except Exception:
        return 1


def find_source(name):
    """Returns (path, app_specific). Icons only found in desktop themes count as generic."""
    if os.path.isabs(name):
        return (name if os.path.exists(name) else None), False
    stem = re.sub(r"\.(png|svg|xpm|ico)$", "", name)
    ok = lambda c: c.endswith((".svg", ".png", ".xpm", ".ico")) and "symbolic" not in c and not c.startswith(OUT + "/")
    app = [c for base in ICON_BASES for c in glob.glob(f"{base}/hicolor/*/apps/{stem}.*")]
    app += glob.glob(f"/usr/share/pixmaps/{stem}.*")
    app = [c for c in app if ok(c)]
    if app:
        return max(app, key=size_score), True
    themed = []
    for base in ICON_BASES:
        for theme in ("WhiteSur-dark", "WhiteSur", "breeze-dark", "breeze", "Adwaita"):
            themed += glob.glob(f"{base}/{theme}/**/{stem}.*", recursive=True)
    themed = [c for c in themed if ok(c)]
    return (max(themed, key=size_score), False) if themed else (None, False)


# ---------- drawing ----------

def load_image(path):
    if path.endswith(".svg"):
        png = subprocess.run(["rsvg-convert", "-w", str(MASTER * 2), "-h", str(MASTER * 2), "-a", path],
                             capture_output=True, check=True).stdout
        return Image.open(io.BytesIO(png)).convert("RGBA")
    if path.endswith(".xpm"):   # Pillow can't read many XPMs; let ImageMagick convert
        png = subprocess.run(["magick", path, "png:-"], capture_output=True, check=True).stdout
        return Image.open(io.BytesIO(png)).convert("RGBA")
    img = Image.open(path)
    if path.endswith(".ico") and img.info.get("sizes"):
        img.size = max(img.info["sizes"])
    return img.convert("RGBA")


def rounded_mask(size, radius, scale=4):
    big = Image.new("L", (size * scale, size * scale), 0)
    ImageDraw.Draw(big).rounded_rectangle((0, 0, size * scale - 1, size * scale - 1), radius * scale, fill=255)
    return big.resize((size, size), Image.LANCZOS)


def gradient(colors, size):
    (r1, g1, b1), (r2, g2, b2) = colors
    col = Image.new("RGBA", (1, size))
    for y in range(size):
        t = y / (size - 1)
        col.putpixel((0, y), (round(r1 + (r2 - r1) * t), round(g1 + (g2 - g1) * t), round(b1 + (b2 - b1) * t), 255))
    return col.resize((size, size))


def classify(img):
    """'rounded': already a rounded square, kept as drawn. 'tile': a hard-cornered square.
    'logo': anything else."""
    alpha = img.getchannel("A")
    box = alpha.point(lambda a: 255 if a > 128 else 0).getbbox()
    if not box:
        return "logo", img.getbbox()
    w, h = box[2] - box[0], box[3] - box[1]
    solid = alpha.crop(box).point(lambda a: 255 if a > 128 else 0)
    if not (ImageStat.Stat(solid).mean[0] / 255 > 0.86 and 0.9 < w / h < 1.11):
        return "logo", box
    # A real rounded corner (radius >= ~12% of the side) is still see-through 3% in from each corner;
    # squares with a clipped pixel or two aren't, and get WhiteSur's corners instead.
    dx, dy = max(1, round(w * 0.03)), max(1, round(h * 0.03))
    corners = [solid.getpixel(p) for p in ((dx, dy), (w - 1 - dx, dy), (dx, h - 1 - dy), (w - 1 - dx, h - 1 - dy))]
    return ("rounded" if max(corners) == 0 and max(w, h) > 64 else "tile"), box


def strip_frame(img):
    """Old low-res Windows-style tiles carry a dark frame or bevel on all four sides: cut it off.
    A dark edge on only some sides is part of the design and is kept."""
    w, h = img.size
    if max(w, h) > 64:
        return img
    gray, a = img.convert("L"), img.getchannel("A")
    center = ImageStat.Stat(gray.crop((w // 4, h // 4, 3 * w // 4, 3 * h // 4))).mean[0]

    def depth(ring):
        n = 0
        while n < min(w, h) * 0.14:
            g, al = ring(n)
            if ImageStat.Stat(al).mean[0] > 200 and ImageStat.Stat(g).mean[0] > 0.72 * center:
                break
            n += 1
        return n

    cut = min(
        depth(lambda n: (gray.crop((0, n, w, n + 1)), a.crop((w // 8, n, w - w // 8, n + 1)))),
        depth(lambda n: (gray.crop((0, h - n - 1, w, h - n)), a.crop((w // 8, h - n - 1, w - w // 8, h - n)))),
        depth(lambda n: (gray.crop((n, 0, n + 1, h)), a.crop((n, h // 8, n + 1, h - h // 8)))),
        depth(lambda n: (gray.crop((w - n - 1, 0, w - n, h)), a.crop((w - n - 1, h // 8, w - n, h - h // 8)))))
    return img.crop((cut + 1, cut + 1, w - cut - 1, h - cut - 1)) if cut else img


def fit(img, size):
    """Resize to size x size; small sources use bicubic (no ringing), big ones Lanczos."""
    if img.size == (size, size):
        return img
    return img.resize((size, size), Image.BICUBIC if max(img.size) < 128 else Image.LANCZOS)


def logo_is_light(img):
    px = [p for p in img.resize((64, 64)).getdata() if p[3] > 128]
    if not px:
        return False
    return sum(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b, _ in px) / len(px) / 255 > 0.78


def build(src_path):
    """Returns the 1024px master icon and how it was treated."""
    img = load_image(src_path)
    kind, box = classify(img)
    img = img.crop(box)
    if kind == "rounded":
        tile = fit(img, TILE)
        return place(tile, tile.getchannel("A")), kind
    if kind == "tile":
        tile = fit(strip_frame(img), TILE)
    else:
        tile = gradient(DARK if logo_is_light(img) else LIGHT, TILE)
        inner = int(TILE * LOGO_FRACTION)
        f = inner / max(img.size)
        logo = img.resize((max(1, round(img.width * f)), max(1, round(img.height * f))),
                          Image.BICUBIC if f > 1 else Image.LANCZOS)
        tile.alpha_composite(logo, ((TILE - logo.width) // 2, (TILE - logo.height) // 2))
    mask = rounded_mask(TILE, RADIUS)
    tile.putalpha(Image.composite(tile.getchannel("A"), Image.new("L", mask.size, 0), mask))
    return place(tile, mask), kind


def place(tile, shape):
    """Centre the tile on the canvas with WhiteSur's soft drop shadow."""
    out = Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 0))
    off = (MASTER - TILE) // 2
    shadow = Image.new("L", (MASTER, MASTER), 0)
    shadow.paste(shape.point(lambda a: a * 0.35), (off, off + 8))
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    out.paste(Image.new("RGBA", (MASTER, MASTER), (0, 0, 0, 255)), (0, 0), shadow)
    out.alpha_composite(tile, (off, off))
    return out


def save_sizes(master, name):
    for s in SIZES:
        d = f"{OUT}/{s}x{s}/apps"
        os.makedirs(d, exist_ok=True)
        master.resize((s, s), Image.LANCZOS).save(f"{d}/{name}.png", optimize=True)


# ---------- theme wiring ----------

def write_index():
    dirs = ",".join(f"{s}x{s}/apps" for s in SIZES)
    groups = "".join(f"\n[{s}x{s}/apps]\nSize={s}\nContext=Applications\nType=Fixed\n" for s in SIZES)
    with open(f"{OUT}/index.theme", "w") as f:
        f.write(f"[Icon Theme]\nName={THEME}\nComment=Rounded WhiteSur-style icons made by round-icons.py\n"
                f"Inherits=hicolor\nHidden=true\nDirectories={dirs}\n{groups}")


def link_whitesur(m):
    """Put RoundIcons first in each WhiteSur theme's Inherits= (WhiteSur's own icons still win)."""
    for t in WHITESUR:
        idx = f"{ICONS}/{t}/index.theme"
        if not os.path.isfile(idx):
            continue
        with open(idx) as f:
            text = f.read()
        cur = re.search(r"^Inherits=(.*)$", text, re.M)
        old = cur.group(1) if cur else ""
        if THEME in old.split(","):
            continue
        m["inherits"].setdefault(idx, old)
        new = f"Inherits={THEME}" + (f",{old}" if old else "")
        text = re.sub(r"^Inherits=.*$", new, text, count=1, flags=re.M) if cur else \
            text.replace("[Icon Theme]\n", f"[Icon Theme]\n{new}\n", 1)
        with open(idx, "w") as f:
            f.write(text)


def set_icon(desktop_path, new_icon, m):
    """Point a launcher's main Icon= at new_icon. System launchers get a user copy."""
    user_owned = desktop_path.startswith(H + "/")
    target = desktop_path if user_owned else f"{USER_APPS}/{os.path.basename(desktop_path)}"
    with open(desktop_path, encoding="utf-8") as f:
        text = f.read()
    old = re.search(r"^Icon=(.*)$", text, re.M).group(1)
    if old == new_icon:
        return
    if user_owned:
        m["edited"].setdefault(target, old)
    elif target not in m["copied"]:
        m["copied"].append(target)
    with open(target, "w", encoding="utf-8") as f:
        f.write(re.sub(r"^Icon=.*$", f"Icon={new_icon}", text, count=1, flags=re.M))
    if os.access(desktop_path, os.X_OK):
        os.chmod(target, 0o755)


def refresh_caches():
    for t in [THEME] + WHITESUR:
        if os.path.exists(f"{ICONS}/{t}/index.theme"):
            subprocess.run(["gtk-update-icon-cache", "-f", "-q", f"{ICONS}/{t}"], capture_output=True)
    for c in glob.glob(f"{H}/.cache/icon-cache.kcache"):
        os.remove(c)
    subprocess.run(["kbuildsycoca6"], capture_output=True)


def remove_legacy(m):
    """Earlier versions wrote <name>.svg straight into WhiteSur; clear those out."""
    for name in m["icons"]:
        p = f"{ICONS}/WhiteSur/apps/scalable/{name}.svg"
        if os.path.exists(p) and os.path.getsize(p) > 2000 and "base64" in open(p).read(200):
            os.remove(p)


def undo():
    m = load_manifest()
    remove_legacy(m)
    shutil.rmtree(OUT, ignore_errors=True)
    for idx, old in m["inherits"].items():
        if os.path.exists(idx):
            with open(idx) as f:
                text = f.read()
            with open(idx, "w") as f:
                f.write(re.sub(r"^Inherits=.*$", f"Inherits={old}", text, count=1, flags=re.M))
    for path, old in m["edited"].items():
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                text = f.read()
            with open(path, "w", encoding="utf-8") as f:
                f.write(re.sub(r"^Icon=.*$", f"Icon={old}", text, count=1, flags=re.M))
    for path in m["copied"]:
        if os.path.exists(path):
            os.remove(path)
    if os.path.exists(MANIFEST):
        os.remove(MANIFEST)
    refresh_caches()
    print(f"removed {len(m['icons'])} icons, restored {len(m['edited'])} launchers and "
          f"{len(m['inherits'])} theme files, deleted {len(m['copied'])} launcher copies")


# ---------- main ----------

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--undo", action="store_true")
    ap.add_argument("--preview", metavar="FILE")
    a = ap.parse_args()
    if a.undo:
        return undo()

    m = load_manifest()
    m["copied"] = [p for p in m["copied"] if os.path.exists(p)]
    built, renames = {}, []
    for path, e in launchers():
        icon = original_icon(path, e, m)
        if whitesur_has(icon, m):
            continue
        src, app_specific = find_source(icon)
        if not src:
            print(f"  skip     {e.get('Name')}: no icon file for '{icon}'")
            continue
        unique = app_specific and not re.search(r"\.(png|svg|xpm|ico)$", icon)
        name = icon if unique else "rounded-" + os.path.splitext(os.path.basename(path))[0]
        if name not in built:
            try:
                img, kind = build(src)
            except Exception as ex:
                print(f"  skip     {e.get('Name')}: {ex}")
                continue
            built[name] = (img, src)
            print(f"  {kind:7}  {e.get('Name')}  ->  {name}")
        if not unique:
            renames.append((path, name))

    if a.dry_run:
        print(f"{len(built)} icons would be made (dry run, nothing written)")
    else:
        remove_legacy(m)
        shutil.rmtree(OUT, ignore_errors=True)
        os.makedirs(OUT)
        for name, (img, src) in built.items():
            save_sizes(img, name)
        m["icons"] = {name: src for name, (img, src) in built.items()}
        write_index()
        link_whitesur(m)
        for path, name in renames:
            set_icon(path, name, m)
        save_manifest(m)
        refresh_caches()
        print(f"made {len(built)} icons in {OUT}")

    if a.preview and built:
        cols, cell = 8, 140
        rows = (len(built) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * cell, rows * cell), (48, 48, 48, 255))
        for i, (img, _) in enumerate(built.values()):
            sheet.alpha_composite(img.resize((128, 128), Image.LANCZOS), ((i % cols) * cell + 6, (i // cols) * cell + 6))
        sheet.save(a.preview)
        print(f"preview: {a.preview}")


if __name__ == "__main__":
    sys.exit(main())
