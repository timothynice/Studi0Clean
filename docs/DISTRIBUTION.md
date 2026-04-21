# Distribution

Studi0Clean is currently source-first. The recommended way to share it with other developers is to publish the repo and have them build it locally on their own Macs.

## Recommended install flow

Developers should install it like this:

```bash
git clone https://github.com/timothynice/Studi0Clean.git
cd Studi0Clean
./scripts/install-app.sh
```

That builds the app, installs `Studi0Clean.app` into `/Applications`, and opens it.

If someone only wants a local bundle in `dist/` without installing it:

```bash
./scripts/dev-setup.sh
```

If someone only wants to run it directly from SwiftPM:

```bash
swift run
```

## Why this is the default path

- It matches the actual audience for this app: developers on macOS who can build Swift locally
- It avoids signing and notarization requirements for the default workflow
- It keeps distribution simple: GitHub repo plus local build instructions
- Launch-at-login already has an unsigned-build fallback for local source builds

## Maintainer packaging tools

These scripts are available when you want to make a local release package:

- `./scripts/build-app.sh` builds a local `.app`
- `./scripts/install-app.sh` installs the app into `/Applications`
- `./scripts/package-release.sh` creates `.zip`, `.dmg`, and checksum artifacts in `dist/`
- `./scripts/notarize-app.sh` notarizes an `.app` or `.dmg` when signing credentials are configured

## Optional future signed binary release path

If you later decide to distribute prebuilt macOS downloads, the release scripts already support that. At that point you would need:

- a `Developer ID Application` signing certificate
- notarization credentials
- `CODESIGN_IDENTITY` exported in your shell or CI environment

Supported notarization credential options:

- `NOTARYTOOL_PROFILE`
- `APPLE_ID`, `APPLE_TEAM_ID`, and `APPLE_APP_SPECIFIC_PASSWORD`
- `APPLE_API_KEY_PATH`, `APPLE_API_KEY_ID`, and `APPLE_API_ISSUER_ID`

Once those are configured, `./scripts/package-release.sh` will sign and notarize the generated app bundle and disk image automatically.
