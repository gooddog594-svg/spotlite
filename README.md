# Spotlite — Windows Spotify Lite profile

Spotlite now uses the **original Spotify desktop client** and your existing Spicetify installation. It does not run a second music player or require a Spotify developer ID or Premium account.

## Current preview

The `lite/` directory contains a reversible visual optimisation profile:
- Reduced button and link transitions.
- Hides specific optional podcast/audiobook navigation links where present.
- Keeps playback, login, search, library, adverts, updates and other Spicetify extensions intact by design.
- Uses Spicetify's existing Marketplace, if installed, as the plugin manager.

No background Spotlite process, extra browser engine or replacement Spotify executable is installed. The profile changes presentation only; it does not remove Spotify's underlying modules or establish measurable memory savings.

## Setup (Windows)

1. Install the official desktop Spotify and follow the [official Spicetify setup guide](https://spicetify.app/docs/getting-started). Marketplace is optional.
2. Quit Spotify completely.
3. Download and extract the Spotlite Lite profile from [Releases](https://github.com/gooddog594-svg/spotlite/releases), or use the files in `lite/`.
4. In PowerShell opened in that folder, run `./Spotlite.ps1 -Action Install`, if your system permits scripts. Do not disable security protections.
5. Open your usual Spotify shortcut.

To remove just Spotlite, quit Spotify and run `./Spotlite.ps1 -Action Remove`. This removes only the Spotlite extension registration and its matching file. If Spicetify reports an error, consult its official documentation rather than forcing a patch.

The new profile is experimental. Automated checks cover the extension's injection behavior and script syntax, not live Spotify playback or RAM/CPU usage. Spicetify extensions run in the Spotify interface; third-party extensions are not sandboxed by Spotlite. Only use extensions you trust.

## Legacy versions

The older Windows controller and Android source/releases are retained for reference. New development targets Windows only. Spotlite is unofficial and not affiliated with Spotify.
