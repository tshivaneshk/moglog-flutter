# Security Policy

## Supported Versions

The following versions of **Moglog** (`moglog-flutter`) are currently supported with security updates:

| Version | Supported |
| ------- | --------- |
| 3.2.x   | Yes       |
| 3.1.x   | Security fixes only |
| < 3.1.0 | No        |

## Security Architecture

Moglog is engineered with a **local-first, zero-telemetry** security model:

- **Encrypted On-Device Database:** Watchlists, progress, and metadata are stored locally in SQLite encrypted at rest with **256-bit AES (SQLCipher)**.
- **Hardware-Backed Secrets:** Database keys, TMDB credentials, and backup passphrases are stored via `flutter_secure_storage` (Android Keystore / iOS Keychain) and are never uploaded in plaintext.
- **Zero-Knowledge Portable Backups (`.moglog`):** Password-protected archives use `PBKDF2-HMAC-SHA256` (600,000 iterations) + `AES-256-GCM` (`MOGLOG_ENC_V1`) compatible across Android, iOS, and Moglog Web.
- **Screen & App-Switcher Privacy:** Optional Biometric / Device PIN lock with configurable auto-lock timeout and Android `FLAG_SECURE` app-switcher shielding.
- **Cloud Sync Hardening:** Optional Firebase sync uses strict per-owner Firestore Security Rules, App Check attestation, and chunked payloads with no catch-all rules.
- **Zero Ad / Tracker SDKs:** No third-party advertising, behavioral analytics, or crash-tracking SDKs are bundled.

## Reporting a Vulnerability

Please **do not** report security vulnerabilities through public GitHub issues or discussions.

Instead, report vulnerabilities privately via one of the following channels:

1. **GitHub Security Advisories (Preferred):** Open a private draft advisory at [github.com/tshivaneshk/moglog-flutter/security/advisories/new](https://github.com/tshivaneshk/moglog-flutter/security/advisories/new).
2. **Direct Maintainer Contact:** Reach out privately to the project maintainer (`@tshivaneshk`) with details of the finding.

Please include:
- A clear description of the vulnerability (e.g., cryptographic flaw, key exposure, Firestore rule bypass, deep-link injection, or local storage leak).
- Step-by-step reproduction instructions.
- App version, OS/device version, and build flavor.
- Any proof-of-concept or relevant logs (redacting personal secrets).

We aim to acknowledge reports within **72 hours** and coordinate a fix and responsible disclosure timeline with you.
