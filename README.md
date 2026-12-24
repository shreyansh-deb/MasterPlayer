<p align="center">
  <img src="assets/logo.png" alt="Master Player Logo" width="128" />
</p>

<h1 align="center">Master Player</h1>

A zero-config macOS video player distribution bundling **mpv** with the **ModernZ** UI, tuned HDR/EDR and 4K playback presets, centered subtitles, English audio/subtitle defaults, and a built-in interactive shortcuts overlay — launched via a lightweight native Swift AppKit wrapper.

> **First-Time Install (macOS Gatekeeper)**
> Because releases are ad-hoc signed rather than Apple-notarized, run this once after dragging **Master Player.app** into `/Applications`:
> 1. **Terminal:**
>    ```bash
>    xattr -cr "/Applications/Master Player.app"
>    ```
> 2. **macOS 15+ / 26+:** If macOS still blocks the first launch, open **System Settings → Privacy & Security** and click **Open Anyway**.

## Download

Get the latest installers from the [Releases](https://github.com/shreyansh-deb/MasterPlayer/releases/latest) page:

- **Apple Silicon (M1–M4, macOS 14+):** `MasterPlayer-AppleSilicon.dmg` *(mpv 0.40.0 arm64)*
- **Intel (x86_64, macOS 12+):** `MasterPlayer-Intel.dmg` *(mpv 0.39.0 x86_64)*

## Features

- **4K HDR / EDR Presets:** Automatic `hdr-edr` profile (`bt.2100-pq` / `bt.2020` for PQ/HLG streams), `4k-fast` profile for `width >= 3000` (disables debanding and switches to lighter chroma/downscaling to keep OpenGL frame timings smooth), hardware decoding (`hwdec=auto-safe`), `display-resample` with `oversample` interpolation, and dark-scene debanding.
- **ModernZ UI:** Clean frameless dark-mode window replacing the stock OSC (`osc=no`) with ModernZ icons and smooth trackpad gestures.
- **Centered Subtitles:** Fuzzy auto-loading, centered in the bottom margin (`sub-pos=100`, `sub-margin-y=28`), plus a dedicated `image-subs` profile for PGS/DVD subtitles to prevent stretching or clipping.
- **English Defaults:** Prefers English audio and subtitle tracks (`en, eng, en-US, en-GB, enUS, English`) with matching-audio subtitle selection.
- **Built-in Shortcuts Overlay:** Press `Tab`, `/`, or `?` to toggle the live shortcuts overlay, or `Shift+K` / `Cmd+,` to edit shortcuts.
- **User Overrides Without Touching the App:**
  - Watch-later state is stored in `~/.local/state/master-player/watch_later`.
  - If `~/.config/master-player/mpv.conf` exists, it is automatically loaded with `--include` on top of the bundled config.

## Keyboard Shortcuts

Parsed directly from [`config/input.conf`](./config/input.conf):

| Key | Action | Description |
| --- | --- | --- |
| `TAB` / `/` / `?` | `script-binding toggle-shortcuts` | Toggle built-in shortcuts overlay |
| `K` (`Shift+K`) | `script-binding open-shortcuts` | Edit shortcuts |
| `Meta+,` (`Cmd+,`) | `script-binding open-shortcuts` | Edit shortcuts |
| `b` | `cycle audio` | Change audio track |
| `v` | `cycle sub` | Change subtitle track |
| `s` | `cycle sub-visibility` | Show/hide subtitles |
| `r` | `add sub-pos -1` | Move subtitles up |
| `R` (`Shift+R`) | `add sub-pos +1` | Move subtitles down |
| `g` | `add sub-delay -0.05` | Subtitle delay earlier |
| `h` | `add sub-delay 0.05` | Subtitle delay later |
| `j` | `add audio-delay -0.05` | Audio delay earlier |
| `k` | `add audio-delay 0.05` | Audio delay later |
| `WHEEL_UP` | `add volume 5` | Volume up |
| `WHEEL_DOWN` | `add volume -5` | Volume down |
| `WHEEL_LEFT` | `seek -5` | Seek backward 5s |
| `WHEEL_RIGHT` | `seek 5` | Seek forward 5s |
| `MBTN_LEFT_DBL` | `cycle fullscreen` | Toggle fullscreen |
| `SPACE` | `cycle pause` | Play / pause |
| `f` | `cycle fullscreen` | Toggle fullscreen |
| `ESC` | `set fullscreen no` | Exit fullscreen |
| `q` | `quit` | Quit |
| `e` | `frame-step` | Step forward one frame |
| `a` | `cycle-values video-aspect-override "16:9" "4:3" "2.35:1" "-1"` | Cycle aspect ratio override |
| `LEFT` / `RIGHT` | `seek -10` / `seek 10` | Seek 10s backward / forward |
| `Shift+LEFT` / `Shift+RIGHT` | `seek -3` / `seek 3` | Seek 3s backward / forward |
| `Alt+LEFT` / `Alt+RIGHT` | `seek -60` / `seek 60` | Seek 60s backward / forward |
| `m` | `cycle mute` | Toggle mute |
| `UP` / `DOWN` | `add volume 5` / `add volume -5` | Volume up / down (0–200%) |
| `Ctrl+UP` / `Ctrl+DOWN` | `add volume 5` / `add volume -5` | Volume up / down (0–200%) |
| `[` / `]` | `add speed -0.1` / `add speed 0.1` | Decrease / increase speed |
| `=` | `set speed 1.0` | Reset speed to 1.0× |
| `1` / `2` / `3` | `add brightness -5` / `+5` / `set 0` | Adjust / reset brightness |
| `H` (`Shift+H`) | `script-binding toggle-hdr` | Toggle HDR mode |
| `Ctrl+s` | `screenshot` | Take screenshot |
| `M` (`Shift+M`) | `cycle interpolation` | Toggle motion smoothness |
| `D` (`Shift+D`) | `cycle deband` | Toggle dark-scene debanding |

## Building Locally

```bash
chmod +x ./scripts/build-dmg.sh
./scripts/build-dmg.sh \
  --arch intel \
  --mpv-app "/path/to/mpv.app" \
  --out "./dist/MasterPlayer-Intel.dmg"
```

Replace `--arch intel` with `--arch arm64` to cross-compile the native Swift launcher for Apple Silicon. Optionally place `assets/logo.png` or `assets/logo.icns` in the repo root to replace the bundle icon.

## Credits

- [mpv](https://github.com/mpv-player/mpv) — core media player
- [ModernZ](https://github.com/Samillion/ModernZ) — modern OSC replacement UI
- Prebuilt macOS `mpv` bundles from [laboratory.stolendata.net/~djinn/mpv_osx](https://laboratory.stolendata.net/~djinn/mpv_osx/)

## License

Licensed under the [GNU General Public License v3.0](./LICENSE).
