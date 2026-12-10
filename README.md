# Spotlite v0.11.0 — preview

Spotlite (formerly Needle Zero) is an unofficial, lightweight Spotify companion with an appearance-only plugin store. It requires the official Spotify app to handle account login, playback, adverts and subscription limits. Spotlite itself needs no Spotify developer account, client ID or API key. It is not a standalone streaming client.

## Windows 10 (1809+) / 11, x64

[Download the Windows installer](https://github.com/gooddog594-svg/spotlite/releases/download/v0.11.0/Spotlite-Setup-x64.exe) or visit the [preview release](https://github.com/gooddog594-svg/spotlite/releases/tag/v0.11.0).

Install the official Spotify app, sign in, start a track, then launch Spotlite. The per-user installer adds a Start menu shortcut and an uninstall entry. The installer and app are unsigned. Windows compilation and automated tests passed on GitHub Actions; actual installation, UI runtime and audible playback are not verified. Do not disable security protections to run them.

To build from source with Python 3 and Go 1.23+, run `python installer/build.py`.

## Android

Android companion source, theme catalogue and APK build script are included. See [Actions](https://github.com/gooddog594-svg/spotlite/actions) for the latest build status. A debug APK is a development preview, not a production-signed release. Optional Android notification access exposes media sessions to the companion; the app does not store or transmit notification contents. No device-level or audible playback test has been completed.

## Plugins

Appearance-only themes with version-bound approval. The shared catalogue lives in `catalog/`; run `python3 generate_catalog.py` to regenerate the Windows and Android catalogue files. There is no arbitrary JavaScript execution, audio ad blocking or credential access. Plugin settings are local, not synced between devices.

## Repository status

Windows and Android source, installer source, shared themes and automated build workflows are included. The original Linux source and historical test files from the full project archive have not yet been transferred into this repository.

Spotlite is not affiliated with Spotify.
