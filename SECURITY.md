# Security Policy

## Supported Versions

Only the latest release of Moglog receives security updates.

| Version | Supported |
| ------- | --------- |
| 3.2.x   | Yes       |
| < 3.2.0 | No        |

## Reporting a Vulnerability

If you discover a security vulnerability in Moglog, please **do not** open a public GitHub issue.

Instead, report it privately using one of the following methods:

1. **GitHub Private Vulnerability Reporting:** Use the **Security → Advisories → Report a vulnerability** button on this repository.
2. **Direct Email:** Email `tshivaneshk@gmail.com` with the subject `[Security] Moglog` and include:
   - Affected platform or repository (`moglog-flutter`, `moglog-web`, `moglog-instructions`)
   - Clear reproduction steps or proof of concept
   - Expected impact

You can expect an acknowledgment within 48 hours and regular updates as a fix is prepared and released.

## Data Protection Overview

- **On-Device Protection:** Local watchlists and settings are protected on-device with encryption and excluded from automatic cloud device transfers.
- **Encrypted Backups:** Optional `.moglog` file exports and cloud backups are encrypted client-side before upload or export.
- **No Ad or Tracking SDKs:** Moglog contains zero advertising or third-party behavioral tracking SDKs.
