# Changelog

All notable changes to this project will be documented in this file.


## 2.0.7-alpha - 2027-01-01

### Bug Fixes
- Prevent CI overwrite (CI/release)
- Filter out noisy image bad state (errlog/ImageProvider)
- Remove initializing screen on mobile and desktop
- Recover core isolate stranded by debugger pause-on-start (core)
- Mobile scrub seeks once on release and holds the thumb (ui/watch)
- Remove duplicated restart
- Remove custom file extension restriction (extension/import)
- Don't refresh `createfilter` after `search` fired (search)
- Fix relese CI error (CI)
- Survive avbuild archive relayout and truncated downloads (windows)
- Two-phase pop for the toggle glyph, not a path morph (sidebar)
- Give the re-created tag a CI identity, not just the commit (release)
- Stop build-job uploads from wiping the release notes (release)
- Use flutter 3.50 (CI)
- Fix the bug that cannot refresh the mobile detail page (mobile/detail)
- Fix zooming and wrong positioning on infinite scroll (mobile/manga/webtoon)
- Pick the asset the running build can actually install (update)
- Card the card size from `sm` to `xs2` for more text allocation and less crowded (mobile/favorites)
- Reserve the decoded page height so the strip stops reflowing (manga/webtoon)
- Stable infinite scroll and history resume across chapter flips (manga/webtoon)
- End the reader session when the watch route is left (manga/webtoon)
- Value-equality joins, key-matched tags, awaited deletes (favorite)
- Bound the release body to the tagged range with git-cliff --current (release)
- Align the hero with the sections below and stabilise its loading state (desktop/home)
- Write history for the chapter a chain crossing lands on (reader)
- Restore the compact badge size on tag chips (mobile/detail)
- Sync reader fakes with prepareHistorySave signature (widgetbook)
- Give debug builds their own applicationId (android)
- Decode SAF directory URIs instead of crashing (android)
- Separate tap from scroll by contact duration, to prevent HUD pop up accidentally (reader)
- Use chapter wording and a remaining-pages badge on the play CTA (detail)
- Render the player pane with the mobile layout (setting/player)
- Live readout and bounded mobile tile (setting/slider)
- Incorrect usage for the foregroud color (mobile/favorite)
- Add msvc  and unzip commmand before `flutter-action` (CI/windows)
- A cap change never resumes a paused download (download)
- Keep light tints legible and muted text at 4.5:1 (theme)
- Desktop dialog legibility, alignment and inline sliders (settings)
- Load the next chapter from its .cbz when it is downloaded (reader)
- Pressing an episode's download button no longer opens the row (detail)
- Remove the play glyph from desktop episode tiles (detail)
- Add the missing text for a failed removal (favorite)
- Keep the search and tag header from overflowing (favorite)
- Make removing from Continue Playing undoable (home)
- Sort global results correctly and tighten the mobile page (search)
- Repair broken segments instead of failing the conversion (download)
- End the cast session when leaving the mobile watch page (watch)
- Run debug and release side by side (core)
- Make the full-screen cover respond to taps, drags and double-taps (detail)
- Keep the manga reader up while switching chapters (reader)
- Play a finished download before asking the source (watch)
- Keep the picture when sharpening while paused on Windows (player)
- Keep tablet pages off the screen edges (ui)
- Choosing a folder crashed on Android (setting/download)
- Keep the page still while it loads (home)
- Load the picked mirror from any group (watch)
- Load 30 seconds ahead instead of 10 minutes (player)
- Play through the core only, one quality at a time (player)
- Load only where a run of jumps ends (player)
- Decode on the graphics card on Intel and AMD Linux (player)

### Build
- Link libmiru_core.so with 16 KiB page alignment (android)
- Build miru_core via the dart build hook (windows)

### Documentation
- Unify zh-Hant terminology (readme)
- Rewrite in three languages and add screenshots (readme)
- Mention Anime4K sharpening (readme)

### Features
- Smooth horizontal scroll , double tap zoom(unzoom) and image loading progress (mobille/manga)
- Reader overhaul - scroll-together chapter sheet, scrubber rework, zoom tap fix (watch/manga)
- Unified shell, hero banner and dashboard overhaul (desktop)
- Collapsed rail keeps Frequent Extensions as icon rows (sidebar)
- TMDB movie/show selectable next to AniList (banner)
- Resume-where-you-left + zoom/HUD fixes on Android touch (reader)
- Make title and desciption text selectable (mobile/detail)
- Hide hidden extensions in home rails, feeds and tags (home)
- Add infinite scroll for manga(tested) and novel (mobile/manga & mobile/novel)
- Cutomize page indicator with lower left ,lower right , center by drag and drop (mobile/manga)
- Add book flip animation on the "current reading" episode list (mobile/manga)
- Seamless desktop self-update applied on next launch (update)
- Top-level tab, overlaid cards, single service provider (favorite)
- Rebuild launch dialog with status chip, version delta and technical changelog (update)
- Subtitle styling controls with ASS conversion and delay (player)
- Rebuild the desktop search surface with a page-scoped result cache (search)
- Split the store card and table into their own files (desktop/extension)
- Icon-only segmented control, search routing, and surface polish (desktop)
- Mobile content page catalog with loading/error/content states (widgetbook/mobile)
- Staged failure states with retry, trace, and loading transitions (mobile/detail)
- Render miru-core gRPC failures with code, cause and stack (ui)
- Quality-first download sheet with size estimates (mobile/download)
- Change the app name to `Miru Alpha Debug` when the app stays at debug config (android/debug)
- Offline reading with cbz streaming and direct page downloads (mobile/manga)
- Rebuild the download ui as hub, queue, library and offline series (download)
- Local-resolve guard and grpc test seam (download)
- Ctrl+shift+d/w layout and chrome toggles, story-only captures (widgetbook)
- Adaptive leaf icon for android and windows (icon)
- Download settings section, network-policy gate and value fixes (setting/download)
- Connect to miru-core over unix domain sockets (client)
- Pinwheel sheet picker for colour settings, slider tile de-wheeled (setting/mobile)
- Consolidate list surfaces to latest episode per series (history)
- Show HTTP/gRPC endpoints and the live gRPC transport (setting/network)
- AniList-only tracker panel on the core tile pair (detail)
- Hub screen with entry-keyed slots, queue rows and prefs sheet (download)
- Hub start order, choose-a-slot sheet and offline series rows (download)
- Rework the four mobile download pages for touch (download)
- Forui mobile search, single-source filters and paging (search)
- Unified section actions, trending source picker, editable Quick Access (home)
- Draggable group sheet with drop-to-delete and persisted adds (favorite)
- Page-aware desktop search, forui filter panel, richer global search (search)
- Desktop favorites page with tags, sort and card actions (favorite)
- Desktop detail redesign with forui hero, episode grid/list and sticky tracking (detail)
- Desktop single-source grid, new result tile and synced skeleton (search)
- Per-episode download state and actions on every episode list (detail)
- Rebuild the desktop home around resuming (home)
- Batch download and refresh feedback on desktop (detail)
- Launcher-style shortcut arranging in Quick Access (home)
- Snap group chips into place in the group sheet (favorite)
- Rebuild the mobile page around finding and resuming (history)
- Two-stage swipe to remove (lists)
- Context menu instead of action sheets on mobile (ui)
- Batch editing on mobile (favorite)
- Fuller menu on Continue Playing cards (home)
- Show the user's own lists from AniList and TMDB (tracking)
- Mark saved titles in results and tighten the spacing (search)
- Readable accent text and shared menu, scroll and sheet fixes (ui)
- Progress on the tiles and tags that save at once (favorite)
- Rebuild the mobile page and split it by section (detail)
- Long-press menu on single-source results (search)
- Mini player switch and subtitle sliders for the player panel (settings)
- Mini player, resume button and a touch-sized mobile player (watch)
- Episode ranges follow the scroll (detail)
- Track titles on TMDB and keep the state with the detail (tracking)
- Rework the mobile reader's HUD, chapter list and brightness (reader)
- Show stack traces in a fixed-width font (ui)
- Redesign desktop History and share one type filter (library)
- Rebuild the desktop video player with custom shortcuts (player)
- Write a slim, capped miru.log in batches (log)
- Add a desktop Downloads page (download)
- Slide the desktop video page up and close it with a chevron (player)
- Add Anime4K sharpening and upscaling (player)
- Add a tablet layout (ui)
- Back up and restore the library, by hand or on a schedule (backup)
- Show what a video is waiting for and why it fails (watch)
- Open videos in mpv, VLC or another app (player)
- Put a source's filters on its desktop page (search)
- Reset the repositories to the default one (settings)

### Other Changes
- Extend slide time to 800ms (ui/home)
- Add bump target for version-bump commits (make)
- Bump version to 2.0.3-alpha
- Sync CHANGELOG.md with v2.0.3-alpha
- Update to flutter 3.50 and `flutter pub upgrade` (flutter&dependencies)
- 增加繁中簡中翻譯 (readme)
- Catalog stories for the update flow, real phone frame (widgetbook)
- Update deps (deps)
- Bump version to 2.0.4-alpha
- Update deps
- Bump miru-core to the UDS transport build (submodule)
- Regenerate flutter plugin registrants
- Sync pubspec.lock with the app's connectivity_plus dependency (widgetbook)
- Bump version to 2.0.5-alpha
- Search design mockups folder (widgetbook)
- Drop unused strings and align en/zh keys (i18n)
- Regenerate the shortcuts provider (home)
- Regenerate provider hashes
- Update deps (CI)
- Bump version to 2.0.6-alpha
- Update deps from miru-core
- Update miru-core
- Update from miru-core
- Bump version to 2.0.7-alpha

### Refactor
- Single-session riverpod watch content to prevent OOM (ui/watch)
- Remove some messy comment (code-comment)
- Remove the orphaned DomainAppSettings stack (settings)
- Mobile list without dead or irrelevant rows (settings)
- One wheel picker for all bottom sheets (ui)
- Bring the desktop settings in line with mobile (settings)
- Use forui tooltips in the sidebar, search and library (desktop)

### Styling
- Reflow untouched files with dart format
- Apply dart format to files left unformatted in the tree
- Regroup the sidebar nav and lift header/sidebar text sizes (desktop)
- Format files and refresh generated hashes
- Make the top bar and sidebar one frame (desktop)

### Tests
- Add more test on widgetbook for previewing (widget_book)
- EndSession wipes the window so re-entry reloads fresh (manga/webtoon)
- Replace the render suite with pure-logic assertions
- Un-wedge the suite, share the fakes, drop duplicate cases (download)
- Table-drive the per-media-type provider cases (download)
- Drop cases for the old both-ways chapter prefetch (reader)

### Dev
- Adding flag for noising loggin (logging)
## 2.0.2-alpha - 2026-10-31

### Bug Fixes
- Enhance play button  and thunmnail zooming (mobile/detail)
- Add download in quich access and ability to remove watch entry in continue watch (mobile/home)
- Remove `marionette` in release mode
- Windows.build error
- Change ffmpeg binary  source (linux)
- Disable software rendering  + add http header for request (subtitles)
- Previewing only works on debug mode

### Features
- Add error status onto broken extension (search)
- Better extension UI and search UI (mobile)
- Screen brightness (linux)
- DLNA casting via in-process ffmpeg engine, player request parity (cast)
- Render the desktop app inside a 412x915 phone frame by default (app)
- Failure taxonomy, error/loading player overlays and tabbed content body (watch)
- Use cliff to generate changelog (CI)

### Other Changes
- Clean up i18n
- Remove duplicated download info

### Refactor
- Home ,detail page (mobile)

### Tests
- Move widget tests into per-feature ui directories
## 2.0.1-alpha+100002 - 2026-10-15

### Bug Fixes
- Migrate from flutter_in_app_webview to webview_all (CI)
- Shrink-wrap desktop detail action buttons (ui)
- Drive pubspec from the tag instead of guarding against it (ci)

### CI
- Automate versioning and changelog generation (release)
## 2.0.0-alpha1 - 2026-05-02

### Bug Fixes
- Quickjs evaluation issue
- Remove unnecessary folder and executable
- Add CMakeLists.txt for miru_core with build scripts for Linux
- Linux  cmake
- Remove mecessary file
- Change location of .gitattribute
- Build
- Build error on windows machine
- Try decrease size of APK
- Update update `upload-artifact`
- Linux gtk build
- Linux build
- Ububtu linux build
- Update Linux build to use Ubuntu 22.04 and comment out WebKit installation
- Add libsoup-3.0 to dependencies in CI workflow
- Add `alsa`
- Linux CI
- Update ubuntu
- Linux build
- Linux artifacts
- Attempt to decrease ffmpeg lib size in linux
- Linux cmake and video player ui
- Attempt windows build
- Build android
- Build gomobile on workflow
- Fetch submodule(miru_core) before build
- Gombile directory
- Create AAR dir before built by gomobile
- Improve mobile UI
- Dependencies issue on linux build
- Integrate polling mechanism for extension metadata and remove unused extension service
- Refactor UI components and remove unused widgets
- Change default ip address to port 3000
- Mobile provider issues
- Upgrade flutter version (CI)
- Upgrade android target api of gomobile (CI)
- Mobile  page  translation color theme
- Download issue for mp4 and torrent
- Add wakelock and fix json parsing on extension watch
- Use the same path method on windows  with libmiru_core
- Attempt remove permission handler to avoid crash in some device (window)
- Update dependncies and fix some render overflow
- Android init error
- CI build for linux and android
- CI
- Linux build (CI)
- Linux build (CI)
- Linux Build (CI)
- Cmake build for windows
- Add mingw dependencies  into built zip (windows)
- Build error on cmake and split seperate pllatform when building miru core (linux)
- Translations and build error
- Windows build (CI)
- Linux build (CI)
- Remove docs submodule

### CI
- Fix build error

### Chore
- Remove GetX

### Features
- Add macOS window manipulation functionality
- Theme customization
- Video player
- Basic video player
- Video player gesture
- Init manga reader
- Init search page
- Filter history by time and type
- Add search in Latest
- Favorite management
- Android webview support
- Init android video converting
- Init Donwload
- Support miru_core add download ui on linux and android
- Build `ffmpeg_merge` and `miru_core` library
- Fix building error on linux and android
- Add miru_core submodule with initial commit reference
- Add Setting extesnion Page
- Init search page and update submodule
- Refactor network requests and improve UI components
- Init Latest in `forui`
- Init detail
- Init watch
- Add CI workflow for development builds
- Update flutter ` 3.35.4`
- Remove objectbox use miru_core as database instead
- Attempt to build android
- Sign  android apk
- Init setting UI of mobile  layout
- Implement setting groups and improve layout handling for mobile and desktop
- Implement desktop and mobile search pages
- Enhance search functionality and improve loading behavior in search grid view
- Implement webview functionality for desktop and mobile, enhance image widget to support data URLs
- Add more settings for mobile layout
- Add detail page for mobile
- Enhance video player UI with new mobile controls and settings, improve license page, and refine episode selection on detail pages.
- Refactor reader and player components into a new watch directory, introduce new reader , and update core dependencies.
- Rework manga reader with multiple reading modes and zoom, update app icons, and address keyboard overlap.
- Add progress in readme.md
- Implement new application launcher icons for Android and Windows.
- Introduce torrent support for `ExtensionBangumiWatch` and `VideoPlayerPage`.
- Implement gRPC for core service communication and update data models.
- Enhance favorite management with new UI components and logic, introduce a library page, and remove unused bluetooth server utility.
- Mobile libarary overview
- Add animated icon from bottom Navbar
- Save the detail
- Novel reader for mobile
- Init download function and gpc stream for getting extxension metadata
- Refactor HeartButton to be stateless, integrate favorite state management into detail page, and implement platform-specific layouts for the favorite page.
- Enhance desktop UI for search and detail pages, refactor search filter, and add navigation to continue watching and favorites.
- Add single image view mobile detail
- Introduce desktop video player widget and episode card, enhance player settings, and improve search page UX.
- Implement global search functionality for desktop and fix video player volume and brightness.
- Refactor library page navigation, recreate FTab
- Init mobile global search
- Enhance desktop detail experience
- Add episode list reversal to mobile detail page, improve episode group selection, and refine ExtensionType resolution.
- Use the local downloaded content if the resource has existed (video )
- Introduce a dedicated favorite page provider with filtering capabilities and add a novel reader side sheet for desktop.
- Add episode refresh button and update episode model with update and description fields; refactor ExtensionType to 'all' and remove unused core utilities.
- Migrate sheet implementation from `snapping_sheet_2` to `smooth_sheets` and update related dependencies.
- Attempt capture logs into file systems
- Relocate error logs to the app support directory, add alsa dependencies to the build workflow
- Init translation
- Init proxy on desktop
- Init support for  mobile proxy
- Introduce platform-specific error UI and initial theme selection, and improve proxy settings persistence and validation.
- Implement extension settings management with a dedicated UI and new API endpoints. (desktop)
- Init search filter (desktop)
- Init search filter (mobile)
- Anilist support
- Init TMDB
- Implement  mirror selection for watch and restructure provider code base
- Add update filter for extensions, optimize image viewers, and improve UI component layout
- Init  mobile inline code editor
- Add mobile tracking and some UI improvment for anilist and tracking
- Enhance dektop and mobile tracking
- Init support devtool
- Add alpha release ci

### Other Changes
- Add macos_window_utils dependency for macOS support
- Update button size in home and search pages
- Beautify detail page
- Use go router instead of getx router
- Update gradle to 8.10
- Add .gitattributes to mark ffmpeg_merge files as vendored
- Update miru core
- Remove uncessary package
- Use `riverpod generator`  on most provider
- Update CI workflow and README for environment variable usage and dependency versions
- Change android app name and id
- Update pubspec dependencies to latest versions
- Update subproject commit reference in miru-core
- Reorganize the project structure and add mobile detail page initially
- Upgrade dependices and flutter version (`3.28.1`)
- Change windows ffmpeg lib source
- Remove unused imports from mobile detail page and player header.
- Upgrade forui to 0.17.0,
- Make  `main_provider` dart generated
- Add network option to fasthttp and chnage generated gprc  directory
- Update flutter version and dependencies
- Update flutter (to 3.14) and forui (to 0.18)
- Use json_serialize on repolist
- Diagnose ffmpeg lib
- Attempt to print out ffmpeg deps issue verbosly
- Change app name and package name
- Add more  legal info
- Update deps
- Update documentation and project metadata while initializing wiki git hooks

### Refactor
- Watch page
- Linux cmake
- Reorganize project structure
- Streamline network request handling and improve search functionality
- Rename MiruGridTile to MiruDesktopGridTile and introduce MiruMobileTile for better platform differentiation
- Video player provider and related UI components
- Refactor the project structure
- Split manga reader settings into general and page-specific components and improve page navigation.
- Refactoring the player UI and updating dependencies.
- Move favorite page, update home exports, refactor MiruScaffold for separate mobile/desktop bodies, and remove unnecessary logging.
- Unify favorite page layout, enhance favorite and history management, and update CI/CD dependencies.
- Partially  mobile detail and animated icon
- Initialize Miru Core isolate with `RootIsolateToken` and improve FFmpeg DLL path handling and error logging.
- Reorganzie i18n json structure

### Chroe
- Update deps

### Init
- Change to forui
