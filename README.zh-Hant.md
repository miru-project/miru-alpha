# Miru Alpha

[![Dev Build CI](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml/badge.svg)](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml)
[![Latest release](https://img.shields.io/github/v/release/miru-project/miru-alpha?include_prereleases&sort=semver)](https://github.com/miru-project/miru-alpha/releases)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)

[English](README.md) · [简体中文](README.zh-Hans.md) · **繁體中文**

Miru 可以看影片、漫畫和小說，內容來自你安裝的擴充功能。支援 Android、Linux 和
Windows，是 [miru-app](https://github.com/miru-project/miru-app) 的重寫版。

應用程式不內建內容和擴充功能，只預設了一個擴充功能儲存庫的網址。目前仍是 alpha
版本，更新後可能需要重設資料庫或下載內容。

<p align="center">
  <img src=".github/images/desktop.webp" alt="桌面版首頁" width="61%">
  <img src=".github/images/mobile-home.webp" alt="手機版首頁" width="17.6%">
  <img src=".github/images/mobile-favorite.webp" alt="手機版收藏頁" width="17.6%">
</p>
<p align="center"><sub>圖中作品：<a href="https://www.peppercarrot.com">Pepper&amp;Carrot</a>，作者 David Revoy（<a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>，經裁切）；<a href="https://peach.blender.org">Big Buck Bunny</a> 和 <a href="https://durian.blender.org">Sintel</a> © Blender Foundation（<a href="https://creativecommons.org/licenses/by/3.0/">CC BY 3.0</a>）；書籍封面來自 <a href="https://standardebooks.org">Standard Ebooks</a>。</sub></p>

## 安裝

從 [Releases](https://github.com/miru-project/miru-alpha/releases) 下載最新版本：

| 平台 | 檔案 |
| --- | --- |
| Android 9 以上 | `app-arm64-v8a-release.apk`（適用於大多數手機）、`app-armeabi-v7a-release.apk` 或 `app-x86_64-release.apk` |
| Linux | `Miru-Alpha-linux.tar.gz` |
| Windows | `Miru-Alpha-windows.zip` |

打開擴充功能頁面，安裝一個來源，就可以開始搜尋。更多儲存庫可以在擴充功能設定中
新增，原版 miru-app 的儲存庫也能使用。

## 功能

- **影片：** 支援 HLS、直接連結和種子，可切換畫質、載入外掛字幕，可選 Anime4K
  銳化，桌面版可自訂快捷鍵。DLNA 投放為實驗性功能。
- **漫畫：** 由左至右、由右至左和條漫模式。
- **小說：** 分頁、捲動和雙欄排版，字型和主題可調整。
- **收藏庫：** 跨來源搜尋、可加標籤的收藏、歷史記錄和繼續觀看。
- **下載：** 三類內容都可離線觀看，HLS 影片會轉換為 MP4。
- **追蹤：** AniList 和 TMDB，尚不支援自動同步進度。
- **網路：** HTTP 和 SOCKS 代理。

## 從原始碼建置

需要：

- Flutter 3.50.4（stable）和 Go 1.27.5，與 CI 版本一致
- CMake 和 C++ 編譯器
- Android：Android SDK、NDK 和 JDK 17
- Windows：Visual Studio，並安裝「使用 C++ 的桌面開發」
- Linux：以下套件

```bash
# Debian / Ubuntu
sudo apt-get install ninja-build build-essential jq libasound2-dev \
     libgtk-3-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev

# Arch
sudo pacman -S --needed gtk3 webkit2gtk-4.1 git clang cmake ninja jq alsa-lib
```

Go 後端是一個子模組，複製時需要加上 `--recurse-submodules`：

```bash
git clone --recurse-submodules https://github.com/miru-project/miru-alpha.git
cd miru-alpha
dart tool/patch_fvp.dart   # fvp + patches/
flutter pub get
flutter run -d linux       # 或 windows，或 Android 裝置 ID
```

建置發行版本請使用 `flutter build linux`、`flutter build windows` 或
`flutter build apk --split-per-abi`。

TMDB 功能需要你自己的 API 金鑰。可以在應用程式的一般設定中填寫，也可以在
`flutter run` 或 `flutter build` 時傳入：

```bash
--dart-define=TMDB_API_KEY=<key> --dart-define=TMDB_ACCESS_TOKEN=<token>
```

## 參與開發

介面使用 Flutter 編寫（`lib/`）。擴充功能、網路和儲存由 Go 後端
[miru-core](https://github.com/miru-project/miru-core) 處理，建置時會自動編譯並
打包進應用程式。

提交 PR 前請執行 `flutter analyze` 和 `flutter test`。架構、程式碼產生和發行流程見
[DEVELOPMENT.md](DEVELOPMENT.md)，更新記錄見 [CHANGELOG.md](CHANGELOG.md)。

## 授權條款

[GPL-3.0](LICENSE)
