#!/usr/bin/env python3
"""python3 -I scripts/test_make_appcast.py"""
import datetime, io, os, plistlib, sys, unittest, zipfile
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_appcast  # noqa: E402

SPARKLE = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
WHEN = datetime.datetime(2026, 12, 21, 9, 30, tzinfo=datetime.timezone.utc)


def feed(notes="## Fixes\n- one"):
    text = make_appcast.build_appcast("1.46.0", "270", "14.0", "c2lnbmF0dXJl", "1234", notes, WHEN,
                                      "Intermezzo-1.46.0.dmg")
    return ET.fromstring(text.encode())


class BuildAppcastTests(unittest.TestCase):
    def test_item_carries_versions_and_minimum_macos(self):
        item = feed().find("channel/item")
        self.assertEqual(item.findtext(f"{SPARKLE}version"), "270")
        self.assertEqual(item.findtext(f"{SPARKLE}shortVersionString"), "1.46.0")
        self.assertEqual(item.findtext(f"{SPARKLE}minimumSystemVersion"), "14.0")
        self.assertEqual(item.findtext("pubDate"), "Mon, 21 Dec 2026 09:30:00 +0000")

    def test_enclosure_points_at_the_release_asset(self):
        enclosure = feed().find("channel/item/enclosure")
        self.assertEqual(enclosure.get("url"),
                         "https://github.com/usenetj23/Intermezzo/releases/download/1.46.0/Intermezzo-1.46.0.dmg")
        self.assertEqual(enclosure.get(f"{SPARKLE}edSignature"), "c2lnbmF0dXJl")
        self.assertEqual(enclosure.get("length"), "1234")

    def test_notes_are_markdown_and_survive_a_cdata_terminator(self):
        notes = "a ]]> b <script>"
        description = feed(notes).find("channel/item/description")
        self.assertEqual(description.get(f"{SPARKLE}format"), "markdown")
        self.assertEqual(description.text, notes)

    def test_bundle_values_are_read_from_the_zip(self):
        buffer = io.BytesIO()
        info = {"CFBundleShortVersionString": "1.46.0", "CFBundleVersion": "270", "LSMinimumSystemVersion": "14.0"}
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr(make_appcast.APP_PLIST, plistlib.dumps(info))
        buffer.seek(0)
        self.assertEqual(make_appcast.read_bundle(buffer), ("1.46.0", "270", "14.0"))

    def test_the_archive_name_must_match_the_version_inside(self):
        self.assertIsNone(make_appcast.name_problem("dist/Intermezzo-1.46.0.dmg", "1.46.0"))
        self.assertIsNone(make_appcast.name_problem("Intermezzo-1.46.0.zip", "1.46.0"))
        self.assertIn("expected", make_appcast.name_problem("Intermezzo-1.45.2.dmg", "1.46.0"))
        self.assertIn("dmg or zip", make_appcast.name_problem("Intermezzo-1.46.0.pkg", "1.46.0"))

    def test_sign_update_follows_the_build_scratch_folder(self):
        self.assertEqual(make_appcast.sign_update_path({"INTERMEZZO_SCRATCH": "/x"}),
                         "/x/artifacts/sparkle/Sparkle/bin/sign_update")
        self.assertTrue(make_appcast.sign_update_path({}).endswith("/.cache/intermezzo-build/artifacts/sparkle/Sparkle/bin/sign_update"))

    def test_signature_is_parsed_from_sign_update_output(self):
        out = 'sparkle:edSignature="abc+/=" length="42"\n'
        self.assertEqual(make_appcast.SIGNATURE.search(out).groups(), ("abc+/=", "42"))


if __name__ == "__main__":
    unittest.main()
