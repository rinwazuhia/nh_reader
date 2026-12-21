# NH Reader

**NH Reader** is an open-source, unofficial **Flutter** mobile client for the **nhentai REST API v2** (`OpenAPI 3.1.0`). Built with **Dart** and **Riverpod** for **Android**, it delivers a fast, smooth, and customizable manga / doujinshi reading experience with offline downloads, configurable storage folders, full-screen zoom, tag filtering, and account synchronization.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Android-ARM64-3DDC84?logo=android&logoColor=white)](https://github.com/rinwazuhia/nh_reader/releases/latest)
[![API](https://img.shields.io/badge/API-nhentai%20REST%20v2-ED2553)](https://nhentai.net/api/v2/docs)
[![Release](https://img.shields.io/github/v/release/rinwazuhia/nh_reader?color=ED2553)](https://github.com/rinwazuhia/nh_reader/releases/latest)

---

## Key Features

### Browse, Search & Discovery
- **Explore & Popular Today**: Browse Latest Uploads (25 galleries per page with centered incomplete/odd last row across all grids) and Popular Today carousel.
- **Advanced Search**: Tag autocomplete, syntax guide (`artist:`, `tag:`, `language:`, `pages:`, `favorites:`, `uploaded:`, negation `-`), sort options, and instant **skeleton loading** with pagination progress feedback.
- **Tags Browser**: Explore tags by type (`tag`, `artist`, `character`, `parody`, `group`, `language`, `category`) and jump directly into filtered galleries.
- **Open by ID & Random Gallery**: Jump to any gallery ID or open a random gallery from the Explore bar.

### Gallery Detail
- **Fullscreen Zoomable Cover**: Tap the cover image to preview fullscreen with pinch-to-zoom, animated double-tap zoom, pan, and reset controls.
- **Complete Upload Date**: Displays both the calendar upload date and detailed elapsed duration (`d MMM yyyy • Xy Ymo Zd ago`).
- **Clickable `Pages` Filter**: Tap the `Pages` chip below `Category` to search galleries with the exact same page count (`pages:<count>`).
- **Non-Abbreviated Resume Button**: Clear `Continue • Page <N>` button that scales cleanly on narrow screens.
- **Related Galleries, Comments & Suggestions**: View related releases, read/post/flag comments, and vote on community tag suggestions.

### Smooth Multi-Mode Reader
- **3 Reading Modes**: Horizontal (LTR), Manga (RTL), and Vertical Webtoon.
- **Conflict-Free Zoom**: Pinch-to-zoom (`1.0x–5.0x`) and animated double-tap zoom (`2.5x`) in **all modes** (online & offline), with automatic scroll locking while zoomed, safe edge-tap navigation, and a HUD reset zoom button.
- **Fast Page Loading**: Direct frame-1 scroll positioning in Vertical Webtoon mode (no unnecessary page 1–2 requests when resuming mid-gallery), neighbor preloading, and page sync across mode switches and bottom slider scrubbing.

### Offline Downloads & Library
- **Public Storage by Default**: Saves offline galleries to `Download/NH Reader/<gallery_id>/` (visible in file managers like ZArchiver) with `.nomedia` to keep your photo gallery clean.
- **Custom Offline Folder Picker**: Choose any folder in Internal Storage directly from **Settings → Offline Download Folder**, create new subfolders inside the built-in picker, or reset back to `Download/NH Reader` anytime.
- **Smart Migration**: One-tap move banner in **Library → Offline** and full-width confirmation dialog when changing folders so existing offline downloads stay organized, plus automatic reading history cover path updates.
- **Clean Cancellation**: Cancelling an active download removes partial files and shows a concise `"Download cancelled"` notice.
- **History & Favorites**: Offline-aware reading history thumbnails (local cover first, automatic CDN fallback if deleted) and synced Favorites when signed in.

### Account, Community & Settings
- **Authentication**: Connect via **API Key** (`Authorization: Key ...`) or **User Token** with secure token storage (`flutter_secure_storage`).
- **Blacklist & Privacy**: Synced tag blacklist with configurable `Blur` or `Hide` display behavior.
- **API Keys, Sessions & Profile**: Manage sessions, API keys, profile settings, and view public user profiles.
- **CDN Mirror Failover & Themes**: Select preferred image/thumbnail CDN mirrors with automatic fallback across mirrors, plus AMOLED/dark theme options.

---

## Download APK (Android)

Pre-built release APKs for Android (`arm64-v8a`) are available on the [Releases page](https://github.com/rinwazuhia/nh_reader/releases/latest).

1. Download the latest `nh_reader-v*-arm64-release.apk`.
2. Open the APK on your Android device and allow **Install unknown apps** if prompted.
3. Grant storage permission when prompted to save offline galleries to `Download/NH Reader/` (or your chosen folder in **Settings**).

---

## Build from Source

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`3.x` / Dart `3.11+`)
- Android SDK / Java 17 (for Android builds)

### Steps
```bash
git clone https://github.com/rinwazuhia/nh_reader.git
cd nh_reader
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

The release APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

---

## Project Structure

```text
nh_reader/
├── android/          # Android native config & storage MethodChannel (MainActivity.kt)
├── assets/icon/      # Custom launcher icon
├── lib/
│   ├── core/         # Constants, Dio client, CDN manager, storage, theme, formatters
│   ├── data/         # API clients, models, OfflineDownloadService
│   ├── presentation/ # Screens (Explore, Search, Tags, Detail, Reader, Library, Account, Settings) & widgets
│   └── providers/    # Riverpod state notifiers & providers
└── test/             # Unit & widget test suite
```
