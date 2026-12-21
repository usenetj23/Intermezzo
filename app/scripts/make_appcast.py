#!/usr/bin/env python3
"""Writes and signs the Sparkle appcast for one notarised release (docs/NOTARIZATION.md, step 5).

    make_appcast.py Intermezzo-1.46.0.dmg [--notes notes.md] [--out appcast.xml]

The feed holds only the newest version: Sparkle offers it to every older one. Versions, the minimum macOS and the
signature come from the archive itself (the notarised disk image; a zip still works); the release notes from the GitHub release (or --notes). The EdDSA key is read
from the login Keychain by Sparkle's sign_update, which also signs the finished feed (SURequireSignedFeed).
"""
import argparse, email.utils, os, plistlib, re, subprocess, sys, tempfile, zipfile
from xml.sax.saxutils import quoteattr

REPO = "usenetj23/Intermezzo"
APP_PLIST = "Intermezzo.app/Contents/Info.plist"
def sign_update_path(env):
    """Sparkle's sign_update in the folder build_app.sh fetched it to (INTERMEZZO_SCRATCH, as there)."""
    scratch = env.get("INTERMEZZO_SCRATCH") or os.path.expanduser("~/.cache/intermezzo-build")
    return os.path.join(scratch, "artifacts/sparkle/Sparkle/bin/sign_update")


SIGN_UPDATE = sign_update_path(os.environ)
SIGNATURE = re.compile(r'sparkle:edSignature="([A-Za-z0-9+/=]+)"\s+length="(\d+)"')


ARCHIVE_KINDS = (".dmg", ".zip")


def bundle_values(info):
    return info["CFBundleShortVersionString"], info["CFBundleVersion"], info["LSMinimumSystemVersion"]


def read_bundle(zip_path):
    """CFBundleShortVersionString, CFBundleVersion and LSMinimumSystemVersion of the app in the zip."""
    with zipfile.ZipFile(zip_path) as archive:
        return bundle_values(plistlib.loads(archive.read(APP_PLIST)))


def read_bundle_dmg(dmg_path):
    """The same values from the app inside a disk image, mounted read-only and out of sight for a moment."""
    mount = tempfile.mkdtemp(prefix="intermezzo-dmg-")
    attached = subprocess.run(["hdiutil", "attach", dmg_path, "-readonly", "-nobrowse", "-noautoopen", "-mountpoint", mount],
                              capture_output=True, text=True)
    if attached.returncode != 0:
        os.rmdir(mount)
        sys.exit(f"hdiutil could not mount {dmg_path}: {attached.stderr.strip()}")
    try:
        with open(os.path.join(mount, APP_PLIST), "rb") as f:
            return bundle_values(plistlib.load(f))
    finally:
        detach(mount)


def detach(mount):
    """Unmounts the image, by force if something still holds it; never deletes files inside a mounted volume."""
    for extra in ([], ["-force"]):
        if subprocess.run(["hdiutil", "detach", mount, "-quiet", *extra]).returncode == 0:
            os.rmdir(mount)
            return
    print(f"warning: {mount} is still mounted; unmount it with: hdiutil detach -force {mount}", file=sys.stderr)


def name_problem(path, short_version):
    """None when the archive is a dmg or zip named for the version it holds, otherwise what is wrong."""
    name = os.path.basename(path)
    ext = os.path.splitext(name)[1].lower()
    if ext not in ARCHIVE_KINDS:
        return f"{name}: the archive must be a dmg or zip"
    expected = f"Intermezzo-{short_version}{ext}"
    return None if name == expected else f"the archive holds {short_version} but is named {name} (expected {expected})"


def cdata(text):
    """Markdown inside CDATA; a literal "]]>" is split so it cannot end the section."""
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def build_appcast(short_version, build, minimum_macos, signature, length, notes, published, archive_name):
    url = f"https://github.com/{REPO}/releases/download/{short_version}/{archive_name}"
    page = f"https://github.com/{REPO}/releases/tag/{short_version}"
    return f"""<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Intermezzo</title>
    <link>https://github.com/{REPO}</link>
    <item>
      <title>Intermezzo {short_version}</title>
      <pubDate>{email.utils.format_datetime(published)}</pubDate>
      <sparkle:version>{build}</sparkle:version>
      <sparkle:shortVersionString>{short_version}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>{minimum_macos}</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>{page}</sparkle:fullReleaseNotesLink>
      <description sparkle:format="markdown">{cdata(notes)}</description>
      <enclosure url={quoteattr(url)} length="{length}" type="application/octet-stream" sparkle:edSignature="{signature}"/>
    </item>
  </channel>
</rss>
"""


def sign_archive(zip_path):
    out = subprocess.run([SIGN_UPDATE, zip_path], check=True, capture_output=True, text=True).stdout
    match = SIGNATURE.search(out)
    if not match:
        sys.exit(f"sign_update gave no signature: {out!r}")
    return match.group(1), match.group(2)


def release_notes(version, notes_file):
    if notes_file:
        with open(notes_file, encoding="utf-8") as f:
            return f.read().strip()
    cmd = ["gh", "release", "view", version, "-R", REPO, "--json", "body", "-q", ".body"]
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("archive", help="Intermezzo-<version>.dmg (or .zip)")
    parser.add_argument("--notes", help="Markdown file; default: the body of the GitHub release")
    parser.add_argument("--out", default="appcast.xml")
    args = parser.parse_args()
    if not os.access(SIGN_UPDATE, os.X_OK):
        sys.exit(f"{SIGN_UPDATE} is missing: run scripts/build_app.sh once, it fetches Sparkle")

    is_dmg = args.archive.lower().endswith(".dmg")
    short_version, build, minimum_macos = (read_bundle_dmg if is_dmg else read_bundle)(args.archive)
    problem = name_problem(args.archive, short_version)
    if problem:
        sys.exit(problem)
    signature, length = sign_archive(args.archive)
    feed = build_appcast(short_version, build, minimum_macos, signature, length,
                         release_notes(short_version, args.notes), email.utils.localtime(),
                         os.path.basename(args.archive))
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=".", delete=False, suffix=".xml") as f:
        f.write(feed)
    os.replace(f.name, args.out)
    subprocess.run([SIGN_UPDATE, args.out], check=True)  # embeds the feed signature
    subprocess.run([SIGN_UPDATE, "--verify", args.out], check=True)
    print(f"{args.out}: Intermezzo {short_version} ({build}), {length} bytes, feed signed and verified")


if __name__ == "__main__":
    main()
