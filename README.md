# macOS App Cloner

A lightweight `run.command` script to clone macOS `.app` bundles (such as **ChatGPT**, **Antigravity**, **Slack**, **Discord**, **VS Code**, etc.) so you can run multiple accounts simultaneously side-by-side.

## Usage

1. Double-click `run.command` in Finder (or run it in Terminal):
   ```zsh
   chmod +x run.command
   ./run.command
   ```
2. Enter the **exact app name** as it appears in `/Applications` (without `.app`), e.g.:
   ```text
   ChatGPT
   ```
3. Enter the **clone number** (e.g. `2`, `3`, etc. — defaults to `2`).
4. Wait a few seconds for the script to duplicate, isolate, re-sign, and launch your cloned app.

> **First-time Finder note:** If macOS blocks `run.command` when double-clicking, right-click `run.command` → **Open**, or run `chmod +x run.command` in Terminal.

## How It Works

1. **Duplicates the bundle:** Copies `/Applications/<AppName>.app` to `/Applications/<AppName> <Num>.app`.
2. **Assigns a unique identity:** Updates `CFBundleIdentifier` (e.g. `com.example.app.clone2`) and `CFBundleDisplayName` in `Contents/Info.plist`, while keeping `CFBundleName` intact so Electron helper apps resolve properly.
3. **Isolates app data & login:** Wraps the original binary (`<Exec>.bin`) with a launcher script that sets an isolated `HOME` (`~/AppClones/<AppName><Num>`) and passes `--user-data-dir=~/AppClones/<AppName><Num>/UserData`.
4. **Re-signs:** Clears extended attributes (`xattr -cr`) and applies an ad-hoc signature (`codesign --force --deep --sign -`) so macOS allows the modified app to run.

## Removing a Clone

- Delete the cloned app from `/Applications/<AppName> <Num>.app`.
- Delete its isolated data folder at `~/AppClones/<AppName><Num>`.

## Limitations

- **Mac App Store & Apple-entitled apps:** Apps that strictly require Apple-signed entitlements (such as iCloud or Keychain Sharing groups) cannot run with an ad-hoc signature.
- **Updates:** Clones do not auto-update with the original app. To update a clone, delete `/Applications/<AppName> <Num>.app` and re-run `run.command`—your login/data in `~/AppClones/` will be preserved.
