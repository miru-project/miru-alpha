# Miru Alpha

[![Dev Build CI](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml/badge.svg)](https://github.com/miru-project/miru-alpha/actions/workflows/prbuild.yml)
[![Latest release](https://img.shields.io/github/v/release/miru-project/miru-alpha?include_prereleases&sort=semver)](https://github.com/miru-project/miru-alpha/releases)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)

[English](README.md) · **简体中文** · [繁體中文](README.zh-Hant.md)

Miru 可以看视频、漫画和小说，内容来自你安装的扩展。支持 Android、Linux 和
Windows，是 [miru-app](https://github.com/miru-project/miru-app) 的重写版。

应用不自带内容和扩展，只预设了一个默认扩展仓库的地址。目前仍是 alpha 版本，
更新后可能需要重置数据库或下载内容。

<p align="center">
  <img src=".github/images/desktop.webp" alt="桌面端主页" width="61%">
  <img src=".github/images/mobile-home.webp" alt="手机端主页" width="17.6%">
  <img src=".github/images/mobile-favorite.webp" alt="手机端收藏页" width="17.6%">
</p>
<p align="center"><sub>图中作品：<a href="https://www.peppercarrot.com">Pepper&amp;Carrot</a>，作者 David Revoy（<a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>，经裁剪）；<a href="https://peach.blender.org">Big Buck Bunny</a> 和 <a href="https://durian.blender.org">Sintel</a> © Blender Foundation（<a href="https://creativecommons.org/licenses/by/3.0/">CC BY 3.0</a>）；图书封面来自 <a href="https://standardebooks.org">Standard Ebooks</a>。</sub></p>

## 安装

从 [Releases](https://github.com/miru-project/miru-alpha/releases) 下载最新版本：

| 平台 | 文件 |
| --- | --- |
| Android 9 及以上 | `app-arm64-v8a-release.apk`（适用于大多数手机）、`app-armeabi-v7a-release.apk` 或 `app-x86_64-release.apk` |
| Linux | `Miru-Alpha-linux.tar.gz` |
| Windows | `Miru-Alpha-windows.zip` |

打开扩展页面，安装一个源，就可以开始搜索。更多仓库可以在扩展设置中添加，
原版 miru-app 的仓库也能使用。

## 功能

- **视频：** 支持 HLS、直链和种子，可切换清晰度、加载外挂字幕，可选 Anime4K
  锐化，桌面端可自定义快捷键。DLNA 投屏为实验性功能。
- **漫画：** 从左到右、从右到左和条漫模式。
- **小说：** 分页、滚动和双栏排版，字体和主题可调。
- **书架：** 跨源搜索、带标签的收藏、历史记录和继续观看。
- **下载：** 三类内容都可离线观看，HLS 视频会转换为 MP4。
- **追踪：** AniList 和 TMDB，暂不支持自动同步进度。
- **网络：** HTTP 和 SOCKS 代理。

## 从源码构建

需要：

- Flutter 3.50.4（stable）和 Go 1.27.5，与 CI 版本一致
- CMake 和 C++ 编译器
- Android：Android SDK、NDK 和 JDK 17
- Windows：Visual Studio，并安装“使用 C++ 的桌面开发”
- Linux：以下软件包

```bash
# Debian / Ubuntu
sudo apt-get install ninja-build build-essential jq libasound2-dev \
     libgtk-3-dev libwebkit2gtk-4.1-dev libsoup-3.0-dev

# Arch
sudo pacman -S --needed gtk3 webkit2gtk-4.1 git clang cmake ninja jq alsa-lib
```

Go 后端是一个子模块，克隆时需要加上 `--recurse-submodules`：

```bash
git clone --recurse-submodules https://github.com/miru-project/miru-alpha.git
cd miru-alpha
dart tool/patch_fvp.dart   # fvp + patches/
flutter pub get
flutter run -d linux       # 或 windows，或 Android 设备 ID
```

构建发布版本请使用 `flutter build linux`、`flutter build windows` 或
`flutter build apk --split-per-abi`。

TMDB 功能需要你自己的 API 密钥。可以在应用的通用设置中填写，也可以在
`flutter run` 或 `flutter build` 时传入：

```bash
--dart-define=TMDB_API_KEY=<key> --dart-define=TMDB_ACCESS_TOKEN=<token>
```

## 参与开发

界面使用 Flutter 编写（`lib/`）。扩展、网络和存储由 Go 后端
[miru-core](https://github.com/miru-project/miru-core) 处理，构建时会自动编译并
打包进应用。

提交 PR 前请运行 `flutter analyze` 和 `flutter test`。架构、代码生成和发布流程见
[DEVELOPMENT.md](DEVELOPMENT.md)，更新记录见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

[GPL-3.0](LICENSE)
