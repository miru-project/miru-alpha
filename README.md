# Miru Alpha

[![Dev Build CI](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml/badge.svg)](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml)
[![Latest release](https://img.shields.io/github/v/release/miru-project/miru-alpha?include_prereleases&sort=semver)](https://github.com/miru-project/miru-alpha/releases)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)

**English** · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md)

Miru plays video and reads manga and novels from sources you install as
extensions. It runs on Android, Linux and Windows, and is a rewrite of
[miru-app](https://github.com/miru-project/miru-app).

The app comes with no content and no extensions, only the address of a default
extension repository. This is alpha software: an update may require resetting
your database or downloads.

<p align="center">
  <img src=".github/images/desktop.webp" alt="Home screen on desktop" width="61%">
  <img src=".github/images/mobile-home.webp" alt="Home on a phone" width="17.6%">
  <img src=".github/images/mobile-favorite.webp" alt="Favorites on a phone" width="17.6%">
</p>
<p align="center"><sub>Artwork shown: <a href="https://www.peppercarrot.com">Pepper&amp;Carrot</a> by David Revoy (<a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>, cropped); <a href="https://peach.blender.org">Big Buck Bunny</a> and <a href="https://durian.blender.org">Sintel</a> © Blender Foundation (<a href="https://creativecommons.org/licenses/by/3.0/">CC BY 3.0</a>); book covers from <a href="https://standardebooks.org">Standard Ebooks</a>.</sub></p>

## Install

Download the latest build from
[Releases](https://github.com/miru-project/miru-alpha/releases):

| Platform | File |
| --- | --- |
| Android 9+ | `app-arm64-v8a-release.apk` (most phones), `app-armeabi-v7a-release.apk` or `app-x86_64-release.apk` |
| Linux | `Miru-Alpha-linux.tar.gz` |
| Windows | `Miru-Alpha-windows.zip` |

Then open the Extensions page, install a source and search it. You can add more
repositories in the extension settings. Repositories made for the original
miru-app also work.

## Features

- **Video:** HLS, direct links and torrents, with quality switching, external
  subtitles, optional Anime4K sharpening and customizable desktop shortcuts.
  DLNA casting is experimental.
- **Manga:** left-to-right, right-to-left and webtoon modes.
- **Novels:** paged, scrolling and two-column layouts, with adjustable fonts
  and themes.
- **Library:** search across all your sources, favorites with tags, history
  and resume.
- **Downloads:** save all three media types for offline use. HLS video is
  converted to MP4.
- **Tracking:** AniList and TMDB. Progress does not sync automatically yet.
- **Network:** HTTP and SOCKS proxies.

## Build from source

You need:

- Flutter 3.50.4 (stable) and Go 1.27.5, the versions CI uses
- CMake and a C++ compiler
- Android: the Android SDK, NDK and JDK 17
- Windows: Visual Studio with "Desktop development with C++"
- Linux: the packages below

```bash
# Debian / Ubuntu
sudo apt-get install ninja-build build-essential jq libasound2-dev \
     libgtk-3-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev

# Arch
sudo pacman -S --needed gtk3 webkit2gtk-4.1 git clang cmake ninja jq alsa-lib
```

The Go backend is a submodule, so clone recursively:

```bash
git clone --recurse-submodules https://github.com/miru-project/miru-alpha.git
cd miru-alpha
dart tool/patch_fvp.dart   # official fvp + patches/
flutter pub get
flutter run -d linux       # or: windows, or an Android device ID
```

For a release build, use `flutter build linux`, `flutter build windows` or
`flutter build apk --split-per-abi`.

TMDB features need your own API key. Enter it in the app's general settings, or
pass credentials to `flutter run` or `flutter build`:

```bash
--dart-define=TMDB_API_KEY=<key> --dart-define=TMDB_ACCESS_TOKEN=<token>
```

## Contributing

The interface is Flutter (`lib/`). Extensions, networking and storage are
handled by [miru-core](https://github.com/miru-project/miru-core), a Go backend
that the build compiles and bundles with the app.

Run `flutter analyze` and `flutter test` before opening a pull request.
[DEVELOPMENT.md](DEVELOPMENT.md) covers the architecture, code generation and
releases; [CHANGELOG.md](CHANGELOG.md) lists what changed.

## License

[GPL-3.0](LICENSE)
