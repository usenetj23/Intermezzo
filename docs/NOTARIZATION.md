# Notarising a release

How to turn the zip that GitHub builds into one that macOS opens without "Open Anyway": sign it with a Developer ID
certificate, let Apple notarise it, staple the ticket, publish it.

State on 20 December 2026: step 2 was tried on the published zip of 1.45.0, all but the attestation check, which could not
reach Sigstore from that Mac. Sending Intermezzo to Apple, the steps after it and the features listed under [Check the app](#5-check-the-app) were not tried yet.

## Facts about this app

| | |
|---|---|
| Bundle identifier | `com.automit.Intermezzo` (never change it: macOS ties permissions to it) |
| Contents | one arm64 executable, no frameworks or helpers, so one signature is enough (no `--deep`) |
| Version | `CFBundleShortVersionString` and `CFBundleVersion` in `app/Support/Info.plist` |
| Provisioning profile | not needed |
| Release file | `Intermezzo-<version>.zip` and its `.sha256` |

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

## What this repository has for it

- `app/Support/Release.entitlements`: notarisation requires the hardened runtime, and that blocks Apple Events, Calendar and
  Location unless the signature names them. Do not sign with `Intermezzo.entitlements`: it asks for HealthKit, a restricted
  entitlement. Without a provisioning profile that allows it macOS refuses to start the app. Drinks therefore stay in
  Intermezzo's own log, as before.
- `.github/workflows/release.yml` makes a draft release, so the ad hoc signed zip is not public before the notarised one has
  replaced it.

## Every release

Use one Terminal window for all steps, they share the variables. Work in a folder that OneDrive or iCloud does not sync:
the attributes they add break the signature.

### 1. Let GitHub build it

Raise both version numbers, commit, push `main` and the tag to `usenetj23/Intermezzo` and wait for the Release workflow. In
a clone where that repository is not `origin`, give its remote name instead:

```bash
V=1.46.0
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
codesign --force --options runtime --timestamp --entitlements "$ENT" --sign "Developer ID Application" Intermezzo.app
codesign --verify --strict --verbose=2 Intermezzo.app
codesign -dvv Intermezzo.app 2>&1 | grep -E "Identifier|flags|Authority|Timestamp"
```

The last command must show `flags=0x10000(runtime)`, `Authority=Developer ID Application`, a `Timestamp` and the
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

### 4. Staple and pack again

A zip cannot carry the ticket, the app inside can. So staple the app and make a **new** zip; `submit.zip` is not for users.

```bash
xcrun stapler staple Intermezzo.app
xcrun stapler validate Intermezzo.app
spctl --assess --type execute --verbose=2 Intermezzo.app
rm "Intermezzo-$V.zip" submit.zip
ditto -c -k --sequesterRsrc --keepParent Intermezzo.app "Intermezzo-$V.zip"
shasum -a 256 "Intermezzo-$V.zip" | tee "Intermezzo-$V.zip.sha256"
```

`spctl` must say `accepted` and `source=Notarized Developer ID`. Change nothing in the app after signing: any change breaks
the signature and the ticket.

### 5. Check the app

Unpack the new zip on a Mac that never ran Intermezzo, after downloading it with a browser or sending it by AirDrop, so that
macOS treats it as downloaded. It must open after the usual "downloaded from the Internet" question, without Privacy &
Security. Then try what the hardened runtime could stop:

- an AppleScript rule and a gallery script (Automation);
- meeting detection (Calendar), weather and the Wi-Fi name (Location);
- pausing music (MediaRemote) and the ambient-light reading;
- the rain and glass effects (Screen Recording) and the typing pause (Input Monitoring);
- Intermezzo's actions in Shortcuts, opening at login, notifications.

If one fails, look for a missing entitlement:

```bash
log show --last 5m --predicate 'process == "tccd" AND eventMessage CONTAINS "entitlement"'
```

### 6. Publish

```bash
gh release upload "$V" "Intermezzo-$V.zip" "Intermezzo-$V.zip.sha256" -R usenetj23/Intermezzo --clobber
gh release edit "$V" -R usenetj23/Intermezzo --draft=false --latest
```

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
covers the notarised zip. Not tried yet. It needs these secrets, best in an environment that asks for approval:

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
| `errSecInternalComponent` | the Keychain is locked or refused the key: run it in Terminal on the Mac itself and choose Always Allow |

Apple: [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution),
[Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow).
