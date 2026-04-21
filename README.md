# Studi0Clean

Native macOS menu bar app for clearing screenshot clutter off your Desktop while you work.

## What it does

- Detects top-level Desktop screenshots named like `Screenshot 2026-04-20 at 10.27.38 AM.png`
- Shows a dirty menu bar icon when screenshots are waiting on the Desktop
- Left-click runs `Quick Clean`
- Right-click opens a control menu for cleanup actions and settings
- Supports three screenshot actions:
  - Archive to `~/Pictures/Studi0Clean/Screenshots/YYYY-MM-DD/`
  - Move to Trash
  - Delete Forever
- Can optionally empty Trash after a successful archive-based quick clean
- Supports launch at login for built app bundles, with an unsigned local-build fallback

## Distribution model

This project is currently source-first. Build it locally on your Mac and run the generated menu bar app.

For the recommended install and optional release-artifact path, see [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## Requirements

- macOS 14 or later
- Xcode or Xcode Command Line Tools with Swift

## Quick start

```bash
git clone https://github.com/timothynice/Studi0Clean.git
cd Studi0Clean
./scripts/dev-setup.sh
```

That builds `dist/Studi0Clean.app` and opens it.

To install into `/Applications`:

```bash
./scripts/install-app.sh
```

If you want to run it without creating the app bundle:

```bash
swift run
```

## Permissions

Studi0Clean may prompt for access to:

- `Desktop`, to scan and move screenshots
- `Pictures`, to archive screenshots
- `Finder` automation, when emptying Trash

If Trash emptying fails, check `System Settings > Privacy & Security > Automation`.

## Menu behavior

- Left-click: quick clean matching Desktop screenshots
- Right-click: open the menu for:
  - Quick Clean Now
  - Empty Trash Now
  - Screenshot action mode
  - Empty Trash With Quick Clean
  - Open Archive Folder
  - Start on Login
  - Quit Studi0Clean

## Useful commands

Build the local app bundle:

```bash
./scripts/build-app.sh
```

Build and install into `/Applications`:

```bash
./scripts/install-app.sh
```

Create local release artifacts for sharing or testing:

```bash
./scripts/package-release.sh
```
