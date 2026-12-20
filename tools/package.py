"""Build the mod zip for the Factorio mod portal: dist/the-old-company_<version>.zip.

    python3 tools/package.py            # build, print size and file count
    python3 tools/package.py --list     # also print every file in the zip

What goes in (docs/publicar.md): only what the game reads, taken from the files git tracks in
mod/the-old-company/ (so untracked leftovers, an old act-1-debug folder or a .DS_Store never get in),
with a symlink replaced by the file it points to. Everything sits under one top folder,
"the-old-company_<version>/": Factorio wants the zip named {mod-name}_{version}.zip and puts no
rule on the folder inside (lua-api.factorio.com/latest/auxiliary/mod-structure.html); that name is
the one the game itself uses for downloaded mods.

The zip is the same byte for byte from the same files: sorted entries, one fixed timestamp (the
date of the version in changelog.txt), fixed permissions, no extra fields.
"""
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MOD_NAME = "the-old-company"
MOD_DIR = REPO / "mod" / MOD_NAME
DIST = REPO / "dist"

# what the game reads at the top of the mod folder
TOP_FILES = {"info.json", "changelog.txt", "thumbnail.png", "LICENSE", "settings.lua", "settings-updates.lua",
             "settings-final-fixes.lua", "data.lua", "data-updates.lua", "data-final-fixes.lua", "control.lua"}
TOP_SUFFIXES = {".lua"}  # data.lua and control.lua require the rest (layout.lua, key-list.lua...)
FOLDERS = {"locale", "graphics", "prototypes", "scripts", "sound", "migrations"}
# the one scenario a player sees (since 0.15.0); test scenarios live in tools/factorio/test-mod
SCENARIOS = {MOD_NAME}
SCENARIO_FILES = {"control.lua", "description.json", "image.png", "blueprint.zip"}
# never shipped, even if tracked under a shipped folder
EXCLUDE = [
    re.compile(r"(^|/)\.[^/]*$"),               # .DS_Store, dotfiles
    re.compile(r"\.(py|pyc|md|blend|blend1|psd|xcf|kra|sh)$"),
    re.compile(r"^scripts/[^/]*_test\.lua$"),    # the test drivers: only the test mod's scenarios require them
    re.compile(r"(^|/)(test|tests|docs|node_modules|__pycache__)/"),
]
TEXT_SUFFIXES = {".lua", ".json", ".cfg", ".txt"}


def tracked_files():
    out = subprocess.run(["git", "ls-files", "-z", "--", str(MOD_DIR)], cwd=REPO, check=True,
                         capture_output=True).stdout.decode()
    return sorted(Path(p).relative_to(Path("mod") / MOD_NAME).as_posix() for p in out.split("\0") if p)


def wanted(rel):
    if any(r.search(rel) for r in EXCLUDE):
        return False
    parts = rel.split("/")
    if len(parts) == 1:
        return rel in TOP_FILES or Path(rel).suffix in TOP_SUFFIXES
    if parts[0] == "scenarios":
        if len(parts) < 3 or parts[1] not in SCENARIOS:
            return False
        return parts[2] in SCENARIO_FILES and len(parts) == 3 or parts[2] == "locale"
    return parts[0] in FOLDERS


def version():
    info = json.loads((MOD_DIR / "info.json").read_text())
    if info.get("name") != MOD_NAME:
        raise SystemExit(f"info.json name is {info.get('name')!r}, not {MOD_NAME!r}")
    return info["version"]


def changelog_date(ver):
    """(y, m, d) of this version in changelog.txt; the zip's timestamp. Fails if the version is missing:
    the portal shows the changelog, and a release without its entry is a mistake."""
    text = (MOD_DIR / "changelog.txt").read_text()
    m = re.search(r"^Version: " + re.escape(ver) + r"\s*\nDate: (\d{4})-(\d{2})-(\d{2})", text, re.M)
    if not m:
        raise SystemExit(f"changelog.txt has no 'Version: {ver}' with a 'Date: YYYY-MM-DD' line")
    if not text.startswith("-" * 99 + "\nVersion: " + ver + "\n"):
        raise SystemExit(f"changelog.txt does not start with the separator and Version: {ver}")
    return tuple(int(x) for x in m.groups())


def build(verbose=False):
    ver = version()
    stamp = changelog_date(ver) + (0, 0, 0)
    top = f"{MOD_NAME}_{ver}"
    files = [rel for rel in tracked_files() if wanted(rel)]
    missing = [rel for rel in ("info.json", "changelog.txt", "thumbnail.png", "LICENSE", "control.lua", "data.lua",
                               f"scenarios/{MOD_NAME}/blueprint.zip", f"scenarios/{MOD_NAME}/control.lua")
               if rel not in files]
    if missing:
        raise SystemExit(f"missing from the mod: {', '.join(missing)}")
    DIST.mkdir(exist_ok=True)
    out = DIST / f"{top}.zip"
    tmp = out.with_suffix(".zip.tmp")
    dirs = sorted({"/".join(rel.split("/")[:i]) for rel in files for i in range(1, rel.count("/") + 1)})
    with zipfile.ZipFile(tmp, "w") as z:
        def entry(name, is_dir=False):
            zi = zipfile.ZipInfo(name, date_time=stamp)
            zi.create_system = 3  # unix, so the permissions below mean what they say
            zi.external_attr = ((0o40755 if is_dir else 0o100644) << 16) | (0x10 if is_dir else 0)
            return zi
        z.writestr(entry(top + "/", True), b"")
        for d in dirs:
            z.writestr(entry(f"{top}/{d}/", True), b"")
        for rel in files:
            src = (MOD_DIR / rel).resolve()  # a symlink: the real file
            if not src.is_file():
                raise SystemExit(f"{rel}: not a file ({src})")
            zi = entry(f"{top}/{rel}")
            # PNGs and the map are compressed already
            zi.compress_type = zipfile.ZIP_DEFLATED if src.suffix in TEXT_SUFFIXES else zipfile.ZIP_STORED
            z.writestr(zi, src.read_bytes(), compresslevel=9 if zi.compress_type == zipfile.ZIP_DEFLATED else None)
    tmp.replace(out)

    size = out.stat().st_size
    by_folder = {}
    for rel in files:
        key = rel.split("/")[0] if "/" in rel else "(top)"
        by_folder[key] = by_folder.get(key, 0) + 1
    print(f"{out.relative_to(REPO)}  {size / 1e6:.2f} MB  {len(files)} files under {top}/")
    print("  " + ", ".join(f"{k} {v}" for k, v in sorted(by_folder.items())))
    left = [rel for rel in tracked_files() if rel not in files]
    if left:
        print(f"  left out ({len(left)}): " + ", ".join(left))
    if verbose:
        for rel in files:
            print(f"    {rel}")
    return out


if __name__ == "__main__":
    build("--list" in sys.argv[1:])
