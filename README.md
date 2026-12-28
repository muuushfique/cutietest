# Cutietest

**Cutietest** is an ad-free, unlimited-skip, high-resolution cross-platform mobile music player built with **Flutter**, combining a **Spotify-familiar obsidian dark layout** with **iOS-inspired floating Liquid Glass** controls and dynamic album-art ambient lighting.

---

## Download & Install

Grab the latest prebuilt mobile binaries from the **[GitHub Releases](../../releases/latest)** page:

| Platform | File | Install Notes |
| --- | --- | --- |
| **Android (Recommended)** | `Cutietest-Android-arm64.apk` | Tap to install directly on modern 64-bit Android phones (enable *Install unknown apps* if prompted). |
| **Android (Universal)** | `Cutietest-Android-universal.apk` | Works across all Android ABIs (`arm64-v8a`, `armeabi-v7a`, `x86_64`). |
| **iOS (Unsigned IPA)** | `Cutietest-iOS-unsigned.ipa` | Sideload with **AltStore**, **SideStore**, **Sideloadly**, or **TrollStore**, or build locally with Xcode. |

---

## Features & Reddit-Inspired Spotify Upgrades

- **Pure Music Experience** — zero ads, zero podcasts, zero audiobooks, and zero auto-playing video clutter.
- **Obsidian Liquid Glass Interface** — floating frosted-glass bottom navigation pill, floating swipe-to-skip mini-player, customizable glass blur intensity, and dynamic album-art ambient aurora glow.
- **All-in-One Legal Hi-Res Music Sources**:
  - **Audius** — ad-free streaming (320 kbps) plus original lossless WAV/FLAC masters whenever artists provide them.
  - **Internet Archive Lossless FLAC Vault** — live concerts & studio netlabels in 16-bit and 24-bit FLAC.
  - **Navidrome / Subsonic / OpenSubsonic** — connect your personal server using secure salted MD5 token authentication and stream bit-perfect `format=raw` FLAC.
  - **Local Device Hi-Res Files** — import FLAC, WAV, ALAC, M4A, OGG, Opus, and MP3 directly from your device.
- **Offline Downloads** — download individual tracks or entire playlists in highest available quality for true offline playback.
- **True "Play Next" & Queue Mastery** — separate *Play Next* priority queue, drag-to-reorder, swipe-left to remove, multi-select bulk remove, one-tap *Clear Queue*, and *Save Queue as Playlist*.
- **True Fisher–Yates Random Shuffle** — genuinely random shuffle that restores exact playlist order when toggled off (no forced Smart Shuffle hijacking).
- **Song-Level Blocking** — permanently hide individual tracks (not just whole artists) from shuffles, feeds, and search results.
- **Clean Artist Discographies & Library Controls** — separated Popular / Albums / Singles / Chronological tabs, unlimited pinned playlists (no 4-pin limit), and sorting by **Release Year (Newest / Oldest)** or **Hi-Res Quality**.
- **Time-Synced Lyrics (LRCLIB)** — smooth auto-scrolling synced lyrics where tapping any line jumps straight to that moment.
- **Audiophile Audio Engine** — 10-band studio equalizer (with native Android ExoPlayer hardware DSP), 0–12s smooth crossfade, playback speed control, gentle fade-out sleep timer, and a smart cache manager that cleans cache without touching your offline downloads.

---

## Local Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

To build locally:

```bash
# Android APK
flutter build apk --release

# iOS unsigned IPA (on macOS with Xcode)
flutter build ios --release --no-codesign
```
