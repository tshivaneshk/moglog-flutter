<div align="center">

<img src="assets/images/app_logo2.png" alt="Moglog Logo" width="96" />

<h1>Moglog</h1>

<p>
  <strong>A fast, privacy-first, open-source TV show, K-drama &amp; anime tracker built with Flutter (<code>com.skech.moglog</code>) for Android &amp; iOS.</strong><br/>
  Engineered by <strong>SKECH by T Shivanesh Kumar</strong>.
</p>

<p>
  <a href="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/dart.yml"><img src="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/dart.yml/badge.svg" height="26" alt="Dart CI" /></a>&nbsp;
  <a href="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/swift.yml"><img src="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/swift.yml/badge.svg" height="26" alt="Swift CI" /></a>&nbsp;
  <a href="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/xcode.yml"><img src="https://github.com/tshivaneshk/moglog-flutter/actions/workflows/xcode.yml/badge.svg" height="26" alt="Xcode Build & Analyze" /></a>&nbsp;
  <a href="https://github.com/tshivaneshk/Moglog-Releases/releases/latest"><img src="https://img.shields.io/github/v/release/tshivaneshk/Moglog-Releases?label=Release&color=10B981&style=flat-square" height="26" alt="Release" /></a>
</p>

<p>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square" height="26" alt="License: MIT" /></a>&nbsp;
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/Security-Policy-2E7D52.svg?style=flat-square" height="26" alt="Security Policy" /></a>&nbsp;
  <a href="https://github.com/sponsors/tshivaneshk"><img src="https://img.shields.io/badge/Sponsor-%E2%9D%A4-EA4AAA?style=flat-square&logo=githubsponsors&logoColor=white" height="26" alt="GitHub Sponsors" /></a>&nbsp;
  <a href="https://buymeacoffee.com/tshivaneshk"><img src="https://img.shields.io/badge/Buy%20Me%20a%20Coffee-FFDD00?style=flat-square&logo=buymeacoffee&logoColor=black" height="26" alt="Buy Me a Coffee" /></a>
</p>

</div>

### Moglog Ecosystem

| Platform | Link |
| --- | --- |
| **Android APK & iOS IPA** | [GitHub Releases (`Moglog-Releases`)](https://github.com/tshivaneshk/Moglog-Releases/releases/latest) |
| **Web Companion (PWA)** | [moglog-web.vercel.app](https://moglog-web.vercel.app) |
| **Browser Auto-Tracker Extension** | [Moglog Companion (MV3)](https://github.com/tshivaneshk/moglog-web/tree/main/extension) |
| **Documentation & Setup Guide** | [moglog-instructions.vercel.app](https://moglog-instructions.vercel.app) |

---

## Key Features

- **120 Hz Fluid UI & Adaptive Layouts:** iOS-inspired pure-black OLED dark mode, crisp light mode, dynamic poster ambient tinting, landscape 2-pane splits, and multi-window support.
- **Local-First Encrypted Database:** Full on-device SQLite database encrypted at rest with **256-bit AES (SQLCipher)**, plus hardware-backed secure storage (`Android Keystore` / `iOS Keychain`) for API credentials and passphrases.
- **High-Speed TMDB Integration:** Single-call `append_to_response` metadata hydration, in-flight request deduplication, 7-day persistent detail cache, pooled HTTP keep-alive image caching (`w185` / `w342` / `w500` responsive buckets), and Discover rails (Trending, Popular, Airing Today, On The Air).
- **Multi-Season Tracking & Binge Calculator:** Season breakdowns, episode steppers, next-episode air-date countdowns, estimated binge pace calculators, and completion celebrations.
- **Watch Circle & Taste Blend:** Connect with friends via private invite codes, compare show compatibility scores, race co-watched episodes, and send quick nudges.
- **Bidirectional Cloud Sync:** Optional Google Sign-In + chunked Firestore sync with Last-Write-Wins reconciliation across Android, iPhone, and Web.
- **Portable Encrypted Backups & Universal CSV:** Export/import password-protected `.moglog` archives (`PBKDF2-HMAC-SHA256` 600,000 iterations + `AES-256-GCM`), plus CSV import for Moglog, TV Time, and Trakt.
- **Privacy & Security Controls:** Biometric / Device PIN lock with configurable timeout, Android `FLAG_SECURE` app-switcher privacy shield, and a 30-day Recycle Bin.
- **Background Episode Reminders:** Native `WorkManager` periodic checks with rich poster notifications and deep-link routing.
- **Seamless Upgrade from Kotlin v3.0.x:** Updating from legacy Kotlin `v3.0.73` to Flutter `v3.1.0+` preserves your exact package identity and automatically migrates your SQLCipher database, DataStore settings, and Tink secrets on first launch.

---

## Architecture

```text
moglog-flutter/
├── lib/
│   ├── app/          # App shell, GoRouter navigation, Riverpod providers
│   ├── core/         # Design tokens, SQLCipher & MOGLOG_ENC_V1 crypto, image cache, notifications
│   ├── data/         # Local encrypted DB, TMDB API client, Firestore sync & Watch Circle repos
│   ├── domain/       # Pure Dart models, filters, season progress, stats & Taste Blend logic
│   └── features/     # Modular screens (library, discover, detail, stats, social, settings, onboarding)
├── android/          # Native Android host, WorkManager reminders, v3.0.x migrator
├── ios/              # Native iOS host & AltStore/IPA build config
└── test/             # Unit & widget test suite
```

---

## Security & Privacy

Moglog is designed so **you own your watch data**:
- **Zero telemetry, zero ads, zero tracking SDKs.**
- **Encrypted at rest** using 256-bit AES SQLCipher and hardware-backed key storage.
- **Never stores plaintext TMDB credentials in the cloud.**
- Strict owner-scoped Firestore Security Rules and automated weekly dependency security checks via Dependabot.

To report a security vulnerability privately, please read [SECURITY.md](SECURITY.md).

---

## Getting Started

### Prerequisites
- Flutter SDK (`>= 3.24`, Dart `^3.5.0`)
- Android SDK (API 36) & JDK 17 (or Xcode 16+ for iOS)
- A free TMDB API key ([7-step setup guide](https://moglog-instructions.vercel.app/obtain-api-key))

### Run Locally
```bash
git clone https://github.com/tshivaneshk/moglog-flutter.git
cd moglog-flutter
flutter pub get
flutter run
```

### Run Static Analysis & Tests
```bash
flutter analyze
flutter test
```

### Optional Firebase Setup (Cloud Sync & Watch Circle)
Moglog works fully offline without Firebase. To enable Google Sign-In and Firestore sync on your own fork:
1. Create a Firebase project and register Android package `com.skech.moglog` with your debug/release SHA-1 fingerprints.
2. Download `google-services.json` and place it in `android/app/google-services.json` (git-ignored).
3. Enable Google Sign-In in Firebase Authentication and create a Cloud Firestore database.

### Building a Signed Release APK
Add your signing properties to `android/local.properties` (git-ignored) or export them as environment variables:
```properties
RELEASE_STORE_FILE=/path/to/keystore.jks
RELEASE_STORE_PASSWORD=your_store_password
RELEASE_KEY_ALIAS=your_key_alias
RELEASE_KEY_PASSWORD=your_key_password
```
Then build:
```bash
flutter build apk --release
```

---

## Support & Sponsor

Moglog is **100% free, open-source, and ad-free**. If Moglog makes tracking your favorite shows more enjoyable, consider supporting ongoing development, hosting, and mobile releases:

- **GitHub Sponsors:** [Sponsor `@tshivaneshk` on GitHub](https://github.com/sponsors/tshivaneshk)
- **Buy Me a Coffee:** [buymeacoffee.com/tshivaneshk](https://buymeacoffee.com/tshivaneshk)
- **Ko-fi:** [ko-fi.com/tshivaneshk](https://ko-fi.com/tshivaneshk)
- **Star the repo:** Starring the repository and sharing Moglog with friends helps a ton!

---

## Contributing & Community

Contributions, bug reports, and feature ideas are warmly welcomed!
- Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.
- Please follow our [Code of Conduct](CODE_OF_CONDUCT.md) in all community spaces.
- See [CHANGELOG.md](CHANGELOG.md) for release history.

## License

This project is licensed under the **MIT License** — see [LICENSE](LICENSE) for details.

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB.
