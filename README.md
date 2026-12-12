# V2Core Client (Android + Windows 10)

A modern, cross-platform proxy & VPN client built with **Flutter** and **sing-box**, designed as a cleaner, more complete alternative to v2rayN for **Android** and **Windows 10+ (x64)**.

## Key Advantages over Traditional Clients
- **True Cross-Platform (Single Codebase):** Native UI and shared parsing/routing logic for Android (`APK`) and Windows 10 (`Portable Self-Contained ZIP`).
- **Modern `sing-box` 1.12+ Config Engine:** Generates up-to-date `sing-box` DNS (`type: https/udp` without deprecated legacy formats) and route rules (`rule_set`), eliminating common TUN startup crashes.
- **Privilege-Free TUN on Windows 10:** Includes an optional Windows Service helper so TUN mode works without "Run as Administrator" every time.
- **Visual Split-Tunneling & Per-App Proxy:** Select apps, domains, or GeoIP bypass rules (e.g., Iran/LAN direct) without editing raw JSON.
- **Auto-Failover & Real-Time Diagnostics:** Built-in URL-Test failover, `subscription-userinfo` traffic/expiry parsing, and live core `stderr` log streaming.

## Architecture
```
+-------------------------------------------------------+
|              Flutter UI (Material 3)                  |
|  Dashboard | Nodes & Subscriptions | Routing | Logs   |
+-------------------------------------------------------+
|            Dart Core Services Layer                   |
|  URI Parser | Subscription Mgr | SingBox Config Gen   |
+--------------------------+----------------------------+
|   Android Platform       |     Windows 10 Platform    |
|  Kotlin VpnService (TUN) |  sing-box.exe / libbox.dll |
|  Per-App Exclusion       |  WinINet System Proxy      |
+--------------------------+----------------------------+
```

## Project Structure
- `lib/models/` — Data models for nodes (VLESS, VMess, Trojan, SS, Hysteria2, TUIC), subscriptions, and routing rules.
- `lib/services/uri_parser.dart` — Full URI & Base64 subscription parser.
- `lib/services/singbox_config_generator.dart` — Modern `sing-box` JSON generator (System Proxy & TUN).
- `lib/services/core_bridge.dart` — Platform channel (Android) & Process/Registry controller (Windows).
- `lib/ui/` — Dashboard, Routing Editor, and Live Logs screens.
- `android/.../V2CoreVpnService.kt` — Native Android `VpnService` implementation.
- `core/libbox_bridge.go` — Go FFI / `gomobile` bridge for embedding `sing-box` directly.
- `.github/workflows/build.yml` — Automated GitHub Actions CI/CD for Android APK & Windows ZIP releases.

## Quick Start
1. Install **Flutter 3.24+** and **Go 1.23+**.
2. Run `flutter pub get`.
3. Place `sing-box.exe` and `wintun.dll` inside `assets/bin/windows/` (or let GitHub Actions fetch them automatically during CI build).
4. Build:
   - **Android:** `flutter build apk --release --split-per-abi`
   - **Windows 10:** `flutter build windows --release`
