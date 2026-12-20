"""Publish The Old Company on the Factorio mod portal (docs/publicar.md).

    python3 tools/publish.py publish [--dry-run]   # first release: init_publish + upload with the page
    python3 tools/publish.py upload  [--dry-run]   # a new version of the published mod
    python3 tools/publish.py details [--dry-run] [--source]
                                                   # the page: summary, description, category, tags, license;
                                                   # --source also sends source_url (the GitHub repo)
    python3 tools/publish.py images  [--dry-run]   # the gallery (marketing/portal/gallery.md), in order

The zip is dist/the-old-company_<version>.zip, built again by tools/package.py on every run.
The page text is marketing/portal/ (summary.txt, description.md). The thumbnail on the portal is
the zip's thumbnail.png: the images API has no thumbnail call.

The API key (https://factorio.com/profile, "API keys", with the mod portal scopes) is read only
from $FACTORIO_API_KEY or the file ~/.config/factorio/mod-portal-api-key, and is never printed.

APIs (wiki.factorio.com): Mod_publish_API, Mod_upload_API, Mod_details_API, Mod_images_API.
Only the standard library.
"""
import json
import mimetypes
import os
import re
import secrets
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MOD_NAME = "the-old-company"
PORTAL = REPO / "marketing" / "portal"
API = "https://mods.factorio.com/api/v2"
KEY_FILE = Path.home() / ".config" / "factorio" / "mod-portal-api-key"

# apuesta (20 dic 2026, Claude; Jorge delegó): docs/publicar.md
CATEGORY = "scenarios"
TAGS = ["trains"]
LICENSE = "default_mit"
# the repo goes public later (docs/publicar.md, «Repo público»): source_url is sent only with --source
REPO_URL = "https://github.com/jorgeorejas/the-old-company"
SOURCE_URL = None
HOMEPAGE = None


def api_key(required=True):
    key = os.environ.get("FACTORIO_API_KEY", "").strip()
    if not key and KEY_FILE.is_file():
        key = KEY_FILE.read_text().strip()
    if not key and required:
        raise SystemExit(f"no API key: put it in {KEY_FILE} (chmod 600) or in $FACTORIO_API_KEY")
    return key


def mod_zip(dry):
    """The zip, always built again from the files now in mod/: a zip left in dist/ from before a
    fix with the same version number would otherwise go up stale. The build is reproducible, so
    the same files give the same zip that e2e_package tested. A real send refuses uncommitted
    changes in the mod (package.py reads the working tree)."""
    sys.path.insert(0, str(REPO / "tools"))
    import package
    dirty = subprocess.run(["git", "status", "--porcelain", "--", str(package.MOD_DIR)], cwd=REPO,
                           check=True, capture_output=True, text=True).stdout.strip()
    if dirty:
        msg = f"uncommitted changes in mod/{MOD_NAME}:\n{dirty}"
        if not dry:
            raise SystemExit(msg + "\ncommit them (and run e2e_package) before sending")
        print("warning: " + msg + "\n")
    return package.build()


def page():
    summary = (PORTAL / "summary.txt").read_text().strip()
    description = (PORTAL / "description.md").read_text().strip() + "\n"
    if len(summary) > 500:
        raise SystemExit(f"summary.txt is {len(summary)} characters; the portal takes 500")
    title = json.loads((REPO / "mod" / MOD_NAME / "info.json").read_text())["title"]
    return title, summary, description


def gallery():
    paths = re.findall(r"^\|\s*\d+\s*\|\s*`([^`]+)`", (PORTAL / "gallery.md").read_text(), re.M)
    out = [REPO / p for p in paths]
    for p in out:
        if not p.is_file():
            raise SystemExit(f"gallery.md: {p} not found")
    return out


def multipart(fields, files=()):
    """fields: [(name, value)], repeated names allowed; files: [(name, path)]."""
    boundary = "----toc" + secrets.token_hex(12)
    body = bytearray()
    for name, value in fields:
        body += (f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n").encode()
        body += str(value).encode() + b"\r\n"
    for name, path in files:
        path = Path(path)
        ctype = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        body += (f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"; filename=\"{path.name}\"\r\n"
                 f"Content-Type: {ctype}\r\n\r\n").encode()
        body += path.read_bytes() + b"\r\n"
    body += f"--{boundary}--\r\n".encode()
    return bytes(body), f"multipart/form-data; boundary={boundary}"


def show(fields, files):
    for name, value in fields:
        v = str(value)
        if "\n" in v or len(v) > 100:
            first = v.strip().splitlines()[0]
            v = f"<{len(v)} chars> {first[:90]}{'...' if len(first) > 90 else ''}"
        print(f"      {name} = {v}")
    for name, path in files:
        print(f"      {name} = @{Path(path).relative_to(REPO)} ({Path(path).stat().st_size} bytes)")


def post(url, fields, files=(), key=None, dry=False, label=""):
    """POST multipart; returns the JSON answer. With a key, the Authorization header (never shown)."""
    print(f"POST {url}" + (" [Authorization: Bearer <key>]" if key is not None else "") + (f"  ({label})" if label else ""))
    show(fields, files)
    if dry:
        return None
    body, ctype = multipart(fields, files)
    req = urllib.request.Request(url, data=body, method="POST", headers={"Content-Type": ctype,
                                                                       "User-Agent": "toc-publish/1"})
    if key is not None:
        req.add_header("Authorization", f"Bearer {key}")
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            ans = json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        text = e.read().decode(errors="replace")
        try:
            ans = json.loads(text)
        except ValueError:
            ans = {"error": f"HTTP {e.code}", "message": text[:300]}
    if "error" in ans:
        raise SystemExit(f"  -> {ans['error']}: {ans.get('message', '')}")
    print(f"  -> {json.dumps(ans)[:300]}")
    return ans


def cmd_publish(dry):
    key = api_key(not dry)
    z = mod_zip(dry)
    _, _, description = page()
    ans = post(f"{API}/mods/init_publish", [("mod", MOD_NAME)], key=key, dry=dry, label="init_publish")
    url = ans["upload_url"] if ans else "<upload_url from init_publish>"
    fields = [("description", description), ("category", CATEGORY), ("license", LICENSE)]
    if SOURCE_URL:
        fields.append(("source_url", SOURCE_URL))
    post(url, fields, [("file", z)], dry=dry, label="finish_upload")
    if not dry:
        print(f"published: https://mods.factorio.com/mod/{MOD_NAME}  (then: details, images)")


def cmd_upload(dry):
    key = api_key(not dry)
    z = mod_zip(dry)
    ans = post(f"{API}/mods/releases/init_upload", [("mod", MOD_NAME)], key=key, dry=dry, label="init_upload")
    url = ans["upload_url"] if ans else "<upload_url from init_upload>"
    post(url, [], [("file", z)], dry=dry, label="finish_upload")


def cmd_details(dry):
    key = api_key(not dry)
    title, summary, description = page()
    fields = [("mod", MOD_NAME), ("title", title), ("summary", summary), ("description", description),
              ("category", CATEGORY)] + [("tags", t) for t in TAGS] + [("license", LICENSE), ("deprecated", "false")]
    if HOMEPAGE:
        fields.append(("homepage", HOMEPAGE))
    if SOURCE_URL:
        fields.append(("source_url", SOURCE_URL))
    post(f"{API}/mods/edit_details", fields, key=key, dry=dry, label="edit_details")


def cmd_images(dry):
    key = api_key(not dry)
    ids = []
    for img in gallery():
        ans = post(f"{API}/mods/images/add", [("mod", MOD_NAME)], key=key, dry=dry, label="images/add")
        url = ans["upload_url"] if ans else "<upload_url from images/add>"
        up = post(url, [], [("image", img)], dry=dry, label="images finish_upload")
        ids.append(up["id"] if up else f"<id of {img.name}>")
    post(f"{API}/mods/images/edit", [("mod", MOD_NAME), ("images", ",".join(ids))], key=key, dry=dry,
         label="images/edit: the gallery, in this order")
    print("thumbnail: the portal takes it from the zip's thumbnail.png (no API call)")


COMMANDS = {"publish": cmd_publish, "upload": cmd_upload, "details": cmd_details, "images": cmd_images}


def main(argv):
    cmds = [a for a in argv if not a.startswith("-")]
    if len(cmds) != 1 or cmds[0] not in COMMANDS:
        print(__doc__)
        return 2
    dry = "--dry-run" in argv
    if "--source" in argv:
        global SOURCE_URL
        SOURCE_URL = REPO_URL
    if dry:
        print(f"dry run: nothing is sent. API key: {'found' if api_key(False) else 'not found'} "
              f"(env FACTORIO_API_KEY or {KEY_FILE})\n")
    COMMANDS[cmds[0]](dry)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
