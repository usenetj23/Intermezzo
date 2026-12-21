# Notarising a release

How to turn the zip that GitHub builds into a disk image that macOS opens without "Open Anyway": sign the app with a
Developer ID certificate, let Apple notarise it, staple the ticket, put it in a signed and notarised DMG, publish it.
Since 1.46.1 the release carries the DMG only; the zip from GitHub is the checked input, not a download.

State on 21 December 2026: 1.45.2 was released as a notarised zip; every step up to the draft release was done with the
DMG for 1.46.0, which was then held back for fixes and released as 1.46.1. Apple accepted the app and the DMG, and `spctl` reports `Notarized Developer ID` for both. The features listed under [Check the app](#6-check-the-app) were not tried yet.

## Facts about this app

| | |
|---|---|
| Bundle identifier | `com.automit.Intermezzo` (never change it: macOS ties permissions to it) |
| Contents | one arm64 executable and `Contents/Frameworks/Sparkle.framework` with its helpers `Autoupdate` and `Updater.app` (no XPC services): sign from the inside out, never with `--deep` |
| Version | `CFBundleShortVersionString` and `CFBundleVersion` in `app/Support/Info.plist` |
| Provisioning profile | not needed |
| Release file | `Intermezzo-<version>.dmg` and its `.sha256` (APFS, lzfse, with an Applications link), plus `appcast.xml` |

## One time: the Mac that signs

The certificate and the notary login belong to the developer account, not to one app. The Mac that releases eNGF has both
already. Check:

```bash
security find-identity -v -p codesigning
xcrun notarytool history --keychain-profile engf-notary-2
```

The first must list a `Developer ID Application` identity, the second must answer `Successfully received submission history`.

On another Mac:

1. Certificate: in Keychain Access on the old Mac export "Developer ID Application" with its private key as a `.p12` with a
   password, and open it on the new one. Do not create a new certificate for each Mac, their number is limited.
2. Notary login: make an app-specific password at <https://account.apple.com>, then run the command below. It asks for the
   password and keeps it in the Keychain.

   ```bash
   xcrun notarytool store-credentials engf-notary-2 --apple-id <Apple ID> --team-id <team>
   ```

Never commit the `.p12`, a password or an API key.

### The update key (Sparkle)

Every update and the feed that lists it are signed with an EdDSA key. Its public half is `SUPublicEDKey` in
`app/Support/Info.plist`, and the private half is in the login Keychain of the Mac that releases. `sign_update` and
`generate_keys` come with Sparkle: `scripts/build_app.sh` fetches them into `~/.cache/intermezzo-build/artifacts/sparkle/Sparkle/bin`.

```bash
S=~/.cache/intermezzo-build/artifacts/sparkle/Sparkle/bin
$S/generate_keys -p    # prints the public key if the Keychain already has one
$S/generate_keys       # otherwise creates the pair once and prints the public key for Info.plist
```

Keep an offline copy of the private key (`$S/generate_keys -x <file>`, then into a password manager, not into a
synced folder). **If it is lost, installed copies can never verify an update again** and everyone has to download the
next version by hand. On another Mac: `$S/generate_keys -f <file>`. A build without `SUPublicEDKey` (a fork, a
checkout before the key was added) does not start Sparkle and says so in Settings › About.

## What this repository has for it

- `app/Support/Release.entitlements`: notarisation requires the hardened runtime, and that blocks Apple Events, Calendar and
  Location unless the signature names them. Do not sign with `Intermezzo.entitlements`: it asks for HealthKit, a restricted
  entitlement. Without a provisioning profile that allows it macOS refuses to start the app. Drinks therefore stay in
  Intermezzo's own log, as before.
- `.github/workflows/release.yml` makes a draft release with an attested, ad hoc signed zip. It stays a draft until the
  notarised DMG has replaced the zip (step 7), so the zip is never public.

## Every release

Use one Terminal window for all steps, they share the variables. Work in a folder that OneDrive or iCloud does not sync:
the attributes they add break the signature.

### 1. Let GitHub build it

Raise both version numbers, commit, push `main` and the tag to `usenetj23/Intermezzo` and wait for the Release workflow. In
a clone where that repository is not `origin`, give its remote name instead:

```bash
V=1.46.1
git tag "$V" && git push origin main "$V"
gh run list -R usenetj23/Intermezzo --workflow release.yml --limit 1
gh run watch -R usenetj23/Intermezzo <run id>
```

Sign this build, not a local one: its provenance can be checked.

### 2. Fetch and sign

`ENT` is the full path of `app/Support/Release.entitlements` in your clone.

```bash
ENT=<clone>/app/Support/Release.entitlements
W=$(mktemp -d) && cd "$W"
gh release download "$V" -R usenetj23/Intermezzo -p "Intermezzo-$V.zip"
gh attestation verify "Intermezzo-$V.zip" -R usenetj23/Intermezzo
ditto -x -k "Intermezzo-$V.zip" .
ls Intermezzo.app/Contents/Resources/Metadata.appintents
xattr -cr Intermezzo.app
ID="Developer ID Application"
FW=Intermezzo.app/Contents/Frameworks/Sparkle.framework
codesign --force --options runtime --timestamp --sign "$ID" "$FW/Versions/B/Autoupdate"
codesign --force --options runtime --timestamp --sign "$ID" "$FW/Versions/B/Updater.app"
codesign --force --options runtime --timestamp --sign "$ID" "$FW"
codesign --force --options runtime --timestamp --entitlements "$ENT" --sign "$ID" Intermezzo.app
codesign --verify --strict --verbose=2 Intermezzo.app
codesign -dvv Intermezzo.app 2>&1 | grep -E "Identifier|flags|Authority|Timestamp"
```

Sparkle's helpers first, the app last, and no `--deep`: the app's entitlements must not reach them. The last command must show `flags=0x10000(runtime)`, `Authority=Developer ID Application`, a `Timestamp` and the
identifier from the table.

### 3. Notarise

```bash
ditto -c -k --sequesterRsrc --keepParent Intermezzo.app submit.zip
xcrun notarytool submit submit.zip --keychain-profile engf-notary-2 --wait
```

Go on only after `status: Accepted`. For `Invalid` read the reasons, fix them and begin again at step 2:

```bash
xcrun notarytool log <submission id> --keychain-profile engf-notary-2
```

### 4. Staple and make the disk image

The ticket goes into the app first, so it opens offline even after it was copied out of the image. Then the app goes into
a DMG with a link to Applications, the DMG is signed and notarised too and gets its own ticket. `submit.zip` and the zip
from GitHub are not for users.

```bash
xcrun stapler staple Intermezzo.app
xcrun stapler validate Intermezzo.app
spctl --assess --type execute --verbose=2 Intermezzo.app
rm "Intermezzo-$V.zip" submit.zip
D=$(mktemp -d) && ditto Intermezzo.app "$D/Intermezzo.app" && ln -s /Applications "$D/Applications"
hdiutil create -volname "Intermezzo $V" -srcfolder "$D" -fs APFS -format ULFO "Intermezzo-$V.dmg"
codesign --force --timestamp --sign "$ID" "Intermezzo-$V.dmg"
xcrun notarytool submit "Intermezzo-$V.dmg" --keychain-profile engf-notary-2 --wait
xcrun stapler staple "Intermezzo-$V.dmg"
xcrun stapler validate "Intermezzo-$V.dmg"
spctl --assess --type open --context context:primary-signature --verbose=2 "Intermezzo-$V.dmg"
shasum -a 256 "Intermezzo-$V.dmg" | tee "Intermezzo-$V.dmg.sha256"
```

Both `spctl` checks must say `accepted` and `source=Notarized Developer ID`. `ULFO` is lzfse compression, the format
Sparkle recommends for disk images. Change nothing in the app or the DMG after signing: any change breaks the signature
and the ticket (and, after step 5, the update signature).

### 5. Write the update feed

`appcast.xml` tells installed copies about this version. The script mounts the DMG read-only to read the versions, signs
the DMG and the feed with the update key from the Keychain (the Keychain may ask once, choose Always Allow) and takes the
release notes from the draft release, so write them first.

```bash
<clone>/app/scripts/make_appcast.py "Intermezzo-$V.dmg"
```

It must end with `feed signed and verified`. Do not edit `appcast.xml` afterwards: the app rejects a feed whose
signature does not match. To change the notes, edit the release and run the script again.

### 6. Check the app

Open the new DMG on a Mac that never ran Intermezzo, after downloading it with a browser or sending it by AirDrop, so that
macOS treats it as downloaded, and drag the app to Applications. It must open after the usual "downloaded from the
Internet" question, without Privacy & Security. Then try what the hardened runtime could stop:

- an AppleScript rule and a gallery script (Automation);
- meeting detection (Calendar), weather and the Wi-Fi name (Location);
- pausing music (MediaRemote) and the ambient-light reading;
- the rain and glass effects (Screen Recording) and the typing pause (Input Monitoring);
- Intermezzo's actions in Shortcuts, opening at login, notifications.
- updates: Settings › About shows "New versions" (not the note about a missing key), and "Check now" answers that this
  is the newest version once the release is published. From the second Sparkle release on, install the previous one
  and let it update itself to this one.

If one fails, look for a missing entitlement:

```bash
log show --last 5m --predicate 'process == "tccd" AND eventMessage CONTAINS "entitlement"'
```

### 7. Publish

```bash
gh release upload "$V" "Intermezzo-$V.dmg" "Intermezzo-$V.dmg.sha256" appcast.xml -R usenetj23/Intermezzo --clobber
gh release delete-asset "$V" "Intermezzo-$V.zip" -R usenetj23/Intermezzo -y
gh release delete-asset "$V" "Intermezzo-$V.zip.sha256" -R usenetj23/Intermezzo -y
gh release edit "$V" -R usenetj23/Intermezzo --draft=false --latest
```

Installed copies see the new version only once the release is published and marked latest: they read
`releases/latest/download/appcast.xml`. Check it after publishing:

```bash
curl -sL https://github.com/usenetj23/Intermezzo/releases/latest/download/appcast.xml | grep shortVersionString
```

## With the first release that has Sparkle

- Copies up to 1.45.2 have no Sparkle: their own check still points people to the release page, and they update by hand
  once. From then on Sparkle takes over. Someone who had the daily check on gets "Check daily and ask".
- Sparkle replaces the app in place and keeps the Developer ID signature, so permissions stay.

## With the first notarised release

- **Permissions are asked again, once.** macOS ties them to the signature, and it changes from ad hoc to Developer ID.
  Later releases keep them. If a switch in System Settings is on but the app does not see it, remove the entry and add it
  again, or run `tccutil reset All com.automit.Intermezzo`. macOS may also ask once for the stored AI key. Say so in the
  release notes.
- **Attestation.** The signed zip is not byte for byte the one GitHub attested, so `gh attestation verify` fails for it.
  Change "Verifying a download" in the README: the signature and Apple's ticket replace it
  (`spctl --assess --type execute --verbose=2 /Applications/Intermezzo.app`), or sign on GitHub (below).
- Remove "not notarised" from the README ("First launch", "Installation", and the Polish part) and from `SECURITY.md`.
- `build_app.sh` keeps signing ad hoc for development. Such a build and the released app are different programs to macOS, so
  switching between them asks for the permissions again.

## Later: signing on GitHub

Steps 2 to 4 can run in `release.yml` between "Check that the app carries no build paths" and "Zip". The attestation then
covers the notarised DMG. Not tried yet. It needs these secrets, best in an environment that asks for approval:

- the `.p12` in base64 and its password, imported into a temporary keychain with `security create-keychain`,
  `security import` and `security set-key-partition-list`;
- an App Store Connect API key (`.p8`), its key ID and issuer ID, for
  `notarytool submit --key <file> --key-id <id> --issuer <id> --wait`.

Whoever can read these secrets can sign software in the developer's name.

## Problems

| Sign | Cause |
|---|---|
| `resource fork, Finder information, or similar detritus not allowed` | attributes from OneDrive or Finder: run `xattr -cr` and work outside synced folders |
| `The timestamp service is not available` | no way to `timestamp.apple.com`: a firewall, or a DNS filter that blocks Apple's names |
| `notarytool` hangs or finds no host | the same, for Apple's notary service and its upload servers |
| `gh attestation verify`: `public good verifier is not available` | `gh` could not reach `tuf-repo-cdn.sigstore.dev`: the same causes. Do not skip the check: try another network |
| `Invalid`: hardened runtime not enabled, no secure timestamp | `--options runtime` or `--timestamp` was left out |
| `stapler` error 65 | the app was signed or changed again after it was sent: repeat from step 3 |
| `source=Unnotarized Developer ID` | signed, not notarised yet; normal before step 3 (`syspolicy_check` fails then too) |
| `sign_update`: no key in the Keychain | wrong Mac or user: import the key with `generate_keys -f`, see [The update key](#the-update-key-sparkle) |
| The app reports "the update is improperly signed" | the DMG was changed after `make_appcast.py` (made again, stapled again, uploaded another one): run step 5 again and upload both |
| `errSecInternalComponent` | the Keychain is locked or refused the key: run it in Terminal on the Mac itself and choose Always Allow |

Apple: [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution),
[Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow).
