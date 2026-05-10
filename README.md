# Aura Music

A cross-platform music player built with Flutter, supporting both offline playback from the device library and online streaming via the JioSaavn API. The application integrates Google Mobile Ads for monetization and includes advanced audio features such as a 10-band equalizer, sleep timer, and gesture-based controls.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [License](#license)

---

## Overview

Aura Music operates in two distinct modes:

- **Offline Mode** — Queries and plays audio files stored on the device using the `on_audio_query` package. Users can browse by artist, album, or genre without requiring network access.
- **Online Mode** — Streams music from JioSaavn's catalog with support for search, genre-based browsing, trending charts, artist discographies, and year-based playlists. Songs can be downloaded for offline access.

The app maintains user data (playlists, favorites, listening statistics, preferences) locally via SharedPreferences, ensuring a lightweight footprint with no backend dependency for core functionality.

---

## Features

### Audio Playback
- Background audio service with notification controls using `just_audio` and `audio_service`
- Queue management with shuffle and repeat modes (off, one, all)
- Automatic audio focus handling and headphone detection
- Wakelock support to prevent screen timeout during playback

### Equalizer
- 10-band Android equalizer with real-time frequency adjustment
- Preset configurations for common audio profiles
- Access gated behind rewarded ads (unlocked for 3-hour sessions)

### Music Discovery (Online)
- Full-text search across songs, albums, artists, and playlists
- Genre-based browsing: Romantic, Kuthu, Melody, Folk, Devotional, Rock, and more
- Year-based charts spanning 2018 to 2025
- Curated artist collections with full discography access
- Song suggestions and related content

### Library Management
- Custom playlist creation with add/remove/reorder functionality
- Favorites system supporting both local and online tracks
- Download manager for saving online songs to device storage
- Playlist import from online sources

### Listening Statistics
- Per-song play count and cumulative listen time tracking
- Daily listening activity aggregation
- Top played songs ranking

### Sleep Timer
- Configurable countdown timer with formatted display
- End-of-song termination mode
- Gradual volume fade during the final 2 minutes

### Gesture Controls
- Shake-to-skip using device accelerometer via `sensors_plus`
- 2-second cooldown between activations to prevent false triggers
- Toggle on/off from settings

### Ad Integration
- Google Mobile Ads SDK with banner, interstitial, and rewarded ad formats
- Rewarded ads tied to premium feature unlocks (equalizer access)

---

## Architecture

The application follows a feature-based clean architecture pattern:

- **State Management** — Provider (`ChangeNotifier`) for reactive UI updates
- **Dependency Injection** — GetIt service locator for decoupled service resolution
- **Data Layer** — SharedPreferences for local persistence; HTTP client for API communication
- **Audio Layer** — `just_audio` wrapped in a custom `AudioHandler` extending `BaseAudioHandler` for background playback compliance

### Data Flow

```
UI (Screens / Widgets)
        |
        v
Providers (ChangeNotifier)
        |
        v
Services (AudioHandler, JioSaavnService, PlaylistManager, ...)
        |
        v
Data Sources (SharedPreferences, JioSaavn API, Device Media Store)
```

---

## Tech Stack

| Layer              | Technology                                       |
|--------------------|--------------------------------------------------|
| Framework          | Flutter 3.7.2+, Dart                             |
| Audio Engine       | just_audio, audio_service, audio_session         |
| State Management   | Provider, GetIt, RxDart                          |
| API Integration    | JioSaavn (unofficial API), HTTP                  |
| Ads                | Google Mobile Ads SDK                            |
| Local Storage      | SharedPreferences                                |
| Cloud (optional)   | Firebase Core, Cloud Firestore, Firebase Auth    |
| Device APIs        | on_audio_query, sensors_plus, permission_handler |
| UI                 | Google Fonts, Animations, Palette Generator      |

---

## Project Structure

```
lib/
 ├── main.dart                             # Application entry point
 ├── ui/
 │   └── main_layout.dart                  # Root navigation with mode toggle
 ├── core/
 │   ├── models/
 │   │   └── jiosaavn_models.dart          # Song, Album, Artist data models
 │   ├── services/
 │   │   ├── service_locator.dart          # GetIt dependency registration
 │   │   ├── audio_handler.dart            # Playback engine and background service
 │   │   ├── jiosaavn_service.dart         # JioSaavn API client
 │   │   ├── playlist_manager.dart         # Playlist and favorites persistence
 │   │   ├── download_manager.dart         # Online-to-offline download handler
 │   │   ├── listening_stats_manager.dart  # Play statistics tracking
 │   │   ├── sleep_timer_manager.dart      # Sleep timer logic
 │   │   ├── gesture_control_manager.dart  # Accelerometer gesture handling
 │   │   └── app_mode_manager.dart         # Online/offline mode state
 │   ├── theme/
 │   │   └── app_theme.dart                # Dark theme with accent colors
 │   └── utils/
 │       └── playlist_helpers.dart         # Playlist utility functions
 └── features/
     ├── ads/
     │   └── data/
     │       └── ads_manager.dart          # Ad lifecycle management
     ├── home/
     │   └── presentation/
     │       └── home_screen.dart          # Local music browsing
     ├── search/
     │   └── presentation/
     │       └── search_screen.dart        # Local search interface
     ├── library/
     │   └── presentation/
     │       ├── library_screen.dart       # Library overview
     │       ├── playlist_details_screen.dart
     │       ├── favorites_screen.dart
     │       └── artist_songs_screen.dart
     ├── online/
     │   └── presentation/
     │       ├── online_home_screen.dart   # Streaming home with genres
     │       ├── online_search_screen.dart # Online search
     │       ├── album_detail_screen.dart
     │       ├── artist_detail_screen.dart
     │       └── genre_songs_screen.dart
     ├── player/
     │   └── presentation/
     │       ├── full_player.dart          # Full-screen player with visualizer
     │       ├── mini_player.dart          # Floating mini player widget
     │       ├── queue_screen.dart         # Playback queue management
     │       └── equalizer_screen.dart     # 10-band equalizer interface
     └── stats/
         └── presentation/
             └── stats_screen.dart         # Listening statistics dashboard
```

---

## Getting Started

### Prerequisites

- Flutter SDK 3.7.2 or higher
- Android SDK (API level 21+) for Android builds
- Xcode 14+ for iOS builds (macOS only)

### Installation

```bash
# Clone the repository
git clone https://github.com/<your-username>/aura-music.git
cd aura-music

# Install dependencies
flutter pub get

# Run on a connected device
flutter run
```

### Building for Release

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release

# Windows
flutter build windows --release
```

### Permissions

The app requests the following permissions at runtime:

| Permission          | Purpose                                                  |
|---------------------|----------------------------------------------------------|
| Storage (Read)      | Access audio files on the device                         |
| Storage (Write)     | Save downloaded songs to the public Music directory      |
| Internet            | Online streaming, ad loading, and API calls              |
| Foreground Service  | Background audio playback via notification controls      |
| Wake Lock           | Prevent device sleep during active playback              |

---

## Configuration

### Google Mobile Ads

Ad unit IDs are configured in `lib/features/ads/data/ads_manager.dart`. Replace the existing IDs with your own AdMob unit IDs for production deployment.

### JioSaavn API

The online streaming feature uses an unofficial JioSaavn API proxy. The base URL is defined in `lib/core/services/jiosaavn_service.dart`.

### Firebase (Optional)

Firebase is initialized in `main.dart` with graceful fallback if configuration is unavailable. To enable Firebase features, add your `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) to the respective platform directories.

---

## License

This project is proprietary. All rights reserved.
