#!/usr/bin/env python3
"""Writes and signs the Sparkle appcast for one notarised release (docs/NOTARIZATION.md, step 5).

    make_appcast.py Intermezzo-1.46.0.zip [--notes notes.md] [--out appcast.xml]

The feed holds only the newest version: Sparkle offers it to every older one. Versions, the minimum macOS and the
signature come from the zip itself; the release notes from the GitHub release (or --notes). The EdDSA key is read
from the login Keychain by Sparkle's sign_update, which also signs the finished feed (SURequireSignedFeed).
"""
import argparse, email.utils, os, plistlib, re, subprocess, sys, tempfile, zipfile
from xml.sax.saxutils import quoteattr

REPO = "usenetj23/Intermezzo"
APP_PLIST = "Intermezzo.app/Contents/Info.plist"
SIGN_UPDATE = os.path.expanduser("~/.cache/intermezzo-build/artifacts/sparkle/Sparkle/bin/sign_update")
SIGNATURE = re.compile(r'sparkle:edSignature="([A-Za-z0-9+/=]+)"\s+length="(\d+)"')


def read_bundle(zip_path):
    """CFBundleShortVersionString, CFBundleVersion and LSMinimumSystemVersion of the app in the zip."""
    with zipfile.ZipFile(zip_path) as archive:
        info = plistlib.loads(archive.read(APP_PLIST))
    return info["CFBundleShortVersionString"], info["CFBundleVersion"], info["LSMinimumSystemVersion"]


def cdata(text):
    """Markdown inside CDATA; a literal "]]>" is split so it cannot end the section."""
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def build_appcast(short_version, build, minimum_macos, signature, length, notes, published):
    url = f"https://github.com/{REPO}/releases/download/{short_version}/Intermezzo-{short_version}.zip"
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
    parser.add_argument("zip")
    parser.add_argument("--notes", help="Markdown file; default: the body of the GitHub release")
    parser.add_argument("--out", default="appcast.xml")
    args = parser.parse_args()
    if not os.access(SIGN_UPDATE, os.X_OK):
        sys.exit(f"{SIGN_UPDATE} is missing: run scripts/build_app.sh once, it fetches Sparkle")

    short_version, build, minimum_macos = read_bundle(args.zip)
    expected = f"Intermezzo-{short_version}.zip"
    if os.path.basename(args.zip) != expected:
        sys.exit(f"the zip holds {short_version} but is named {os.path.basename(args.zip)} (expected {expected})")
    signature, length = sign_archive(args.zip)
    feed = build_appcast(short_version, build, minimum_macos, signature, length,
                         release_notes(short_version, args.notes), email.utils.localtime())
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=".", delete=False, suffix=".xml") as f:
        f.write(feed)
    os.replace(f.name, args.out)
    subprocess.run([SIGN_UPDATE, args.out], check=True)  # embeds the feed signature
    subprocess.run([SIGN_UPDATE, "--verify", args.out], check=True)
    print(f"{args.out}: Intermezzo {short_version} ({build}), {length} bytes, feed signed and verified")


if __name__ == "__main__":
    main()
