![Aqloss Banner](assets/banner/github_banner.png)

<div align="center">

[![Release](https://img.shields.io/github/v/release/nokarin-dev/aqloss?style=for-the-badge&color=4F8EF7)](https://github.com/nokarin-dev/aqloss/releases/latest)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg?style=for-the-badge)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?style=for-the-badge&logo=flutter)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20Android-02569B?style=for-the-badge)](#download)

[![Total Downloads](https://img.shields.io/github/downloads/nokarin-dev/aqloss/total?style=for-the-badge&logoColor=%3D&color=3471eb)](https://github.com/nokarin-dev/aqloss/releases)
[![Flathub Downloads](https://img.shields.io/flathub/downloads/xyz.nokarin.aqloss?style=for-the-badge&label=flathub%40installs&color=0451b8)](https://flathub.org/apps/xyz.nokarin.aqloss)
[![Latest Downloads](https://img.shields.io/github/downloads/nokarin-dev/aqloss/latest/total?style=for-the-badge&color=3d47d4)](https://github.com/nokarin-dev/aqloss/releases/latest)
[![Nightly Downloads](https://img.shields.io/github/downloads/nokarin-dev/aqloss/nightly/total?style=for-the-badge&color=3d47d4)](https://github.com/nokarin-dev/aqloss/releases/nightly)

[![Nightly Status](https://img.shields.io/github/actions/workflow/status/nokarin-dev/aqloss/nightly.yml?style=for-the-badge&label=nightly%20build&color=22316e)](https://github.com/nokarin-dev/aqloss/actions/workflows/nightly.yml)
[![Test Status](https://img.shields.io/github/actions/workflow/status/nokarin-dev/aqloss/ci.yml?style=for-the-badge&label=test%20build&color=22316e)](https://github.com/nokarin-dev/aqloss/actions/workflows/ci.yml)

</div>

---

> [!NOTE]
> Windows, Linux, and Android are the platforms I actually ship. macOS and iOS compile; I don't test them regularly.

On Windows, **WASAPI Exclusive** can send the stream straight to the device (no OS mixer). Linux can do the same on ALSA hardware (`hw:`). Volume, EQ, ReplayGain, and the rest of the DSP stay off in that mode - that's the point. Shared mode goes through the mixer. Bit-perfect still needs a DAC/driver that won't resample behind your back.

---

## Screenshot
<div align="center">

| Playing (Default) | Library Detail (Default) | Library Grid (Default)
| --- | --- | --- |
| ![Playing](assets/preview/playing.png) | ![Library_Detail](assets/preview/library_detail.png) | ![Library_Grid](assets/preview/library_grid.png) |

| Playing (M3) | Library Detail (M3) | Library Grid (M3) |
| --- | --- | --- |
| ![Playing-M3](assets/preview/playing-M3.png) | ![Library_Detail-M3](assets/preview/library_detail-M3.png) | ![Library_Grid-M3](assets/preview/library_grid-M3.png) |

</div>

---

## Formats

DSD (`.dsf` / `.dff`) is not supported. Symphonia has no DSD decoder, and I'm not adding a second path for it. AC-3 and E-AC-3 are the exception: Linux, Windows, and macOS packages include a small ffmpeg, and Flathub builds the same one into the app. A local build uses ffmpeg from PATH. Output is downmixed to stereo. Android and iOS do not ship it.

| Format | Extensions | Notes |
| --- | --- | --- |
| FLAC | `.flac` | lossless, up to 32-bit / 384 kHz |
| WAV / AIFF | `.wav` `.aiff` `.aif` | PCM |
| ALAC | `.m4a` | lossless |
| MP3 | `.mp3` | |
| AAC | `.aac` `.m4a` | |
| AC-3 / E-AC-3 | `.m4a` | bundled ffmpeg on desktop, downmixed to stereo |
| Vorbis | `.ogg` | |
| Opus | `.opus` | libopus via Symphonia adapter |
| WavPack | `.wv` | lossless |

---

## Download

GitHub [releases](https://github.com/nokarin-dev/aqloss/releases/latest) (Windows installer/portable, Linux `.deb` / `.rpm` / AppImage / tarball, Android APKs). Linux is also on [Flathub](https://flathub.org/apps/xyz.nokarin.aqloss).

A rolling [nightly](https://github.com/nokarin-dev/aqloss/releases/tag/nightly) from main has those plus unsigned macOS and iOS.

No AUR package yet. They closed new account registration, so I can't upload `aqloss-bin` until that opens again. Use GitHub or Flathub until then.

The Windows installer is not code-signed. SmartScreen will complain; More info → Run anyway.

macOS and iOS compile; I don't test them regularly. They only ship on nightly.

---

## Build

You need Flutter (stable) and Rust (stable). For codegen changes, also `cargo install flutter_rust_bridge_codegen`.

```bash
flutter pub get
flutter_rust_bridge_codegen generate # only if you touch the Rust API
```

```bash
flutter run -d windows
```

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev \
  libasound2-dev libpipewire-0.3-dev libpulse-dev libayatana-appindicator3-dev
flutter run -d linux
```

On Gentoo, install the corresponding native audio libraries before building. To use
PipeWire as the sound server, enable its `sound-server` USE flag first:

```bash
sudo mkdir -p /etc/portage/package.use
echo 'media-video/pipewire sound-server' | sudo tee /etc/portage/package.use/aqloss
sudo emerge --ask media-video/pipewire media-video/wireplumber media-libs/libpulse
```

WirePlumber manages the PipeWire audio graph. Aqloss uses CPAL's native PipeWire
backend when PipeWire has a usable default output, then PulseAudio, then ALSA. If
using PulseAudio instead, its server (`media-sound/pulseaudio-daemon`) must be running;
`media-libs/libpulse` is only the client library.

```bash
flutter run -d android
```

---

## Last.fm / ListenBrainz

Both live under Settings → Integrations. Last.fm needs an API account because this repo is public and I don't ship a key - create one at [last.fm/api/account/create](https://www.last.fm/api/account/create) and paste it in settings. ListenBrainz uses your own user token.

Lua/webhook plugins: see [docs/plugin.md](docs/plugin.md).

---

## Translations

Read [translations.md](docs/translations.md).

---

## Support

- International: [Ko-fi](https://ko-fi.com/nokarin), [Buy Me a Coffee](https://www.buymeacoffee.com/nokarin), [Open Collective](https://opencollective.com/nokarin), [thanks.dev](https://thanks.dev/u/gh/nokarin-dev)
- Indonesia: [Trakteer](https://trakteer.id/nokarin), [Tako](https://tako.id/nokarin)

Also in Settings → Support.

---

## License

```
Aqloss
Copyright © 2025-2026 nokarin-dev

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.
```