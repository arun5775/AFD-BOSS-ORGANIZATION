# AFD BOSS ORGANIZATION — Complete Recon Map

> Reverse-engineered from compiled APK at `/storage/emulated/0/Download/Telegram/AFD/ vada/`

---

## 1. App Identity

| Field | Value |
|-------|-------|
| Android Package | `com.AFD` |
| Dart Package | `AFD_organization` |
| App Name | `AFD` |
| Version Code | `16` |
| Version Name | `1.0.0` |
| Framework | Flutter (Dart) |
| Min SDK | Not specified in manifest |
| Target SDK | Compiled with Kotlin 2.3.20 / Gradle 9.1.0 |
| ABIs | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| Main Activity | `com.AFD.MainActivity` |
| Native libs | `libflutter.so`, `libapp.so`, `libdartjni.so`, `libdatastore_shared_counter.so` |

---

## 2. Permissions

| Permission | Purpose |
|------------|---------|
| `android.permission.INTERNET` | Network access to backend APIs |
| `android.permission.ACCESS_NETWORK_STATE` | Check connectivity before API calls |
| `android.permission.WAKE_LOCK` | Keep device awake via `wakelock_plus` |
| `android.permission.DUMP` | Debug / system dump access |

---

## 3. Dart Source Tree (recovered from `libapp.so` strings)

```
AFD_organization/
├── main.dart                 # App entry point, AFD root widget
├── screens/
│   ├── splash_screen.dart    # Launch/splash screen
│   ├── main_screen.dart      # Primary navigation shell
│   ├── home_tab.dart         # Home/dashboard tab view
│   ├── maintenance_screen.dart # Maintenance mode UI
│   └── webview_screen.dart   # Embedded web content viewer
├── services/
│   └── bot_service.dart      # Backend bot/API communication layer
└── widgets/
    └── prediction_panel.dart # Core AI prediction UI panel
```

---

## 4. External Dependencies (Pub packages)

| Package | Purpose |
|---------|---------|
| `flutter` | UI framework (Material, Cupertino, rendering) |
| `wakelock_plus` | Prevent screen sleep during predictions |
| `webview_flutter` | Render remote web content |
| `url_launcher` | Open external links (Telegram, etc.) |
| `http` | REST API client for backend |
| `shared_preferences` | Local key-value storage |
| `device_info_plus` | Device fingerprinting |
| `path_provider` | Filesystem directory access |
| `google_fonts` | Custom typography (Roboto) |
| `crypto` | SHA-256 hashing |
| `path` | Path manipulation utilities |
| `vector_math` | Matrix/vector math for UI transforms |
| `collection`, `meta`, etc. | Flutter core support libraries |

---

## 5. API Endpoints & External URLs

| URL | Purpose |
|-----|---------|
| `https://AFD.AFD.online/settings.json` | App configuration / feature flags |
| `https://AFD.AFD.online/users.json` | User data / authentication |
| `https://t.me/AFD` | Telegram channel / support |

---

## 6. Key UI Strings (recovered)

| String | Context |
|--------|---------|
| `AI PREDICTION ENGINE` | Main feature header |
| `CALIBRATING PREDICTION MATRIX...` | Loading state |
| `CONNECTING TO QUANTUM SERVER...` | API connection state |
| `Optimizing prediction algorithms...` | Processing state |
| `Initializing quantum processors...` | App init state |
| `Bot Activated` | Bot service status |
| `SYSTEM MAINTENANCE` | Maintenance mode header |
| `Maintenance complete!` | Maintenance resolved |
| `AFD_BET_EXECUTED` | Bet placed confirmation |
| `AFD: Bet placed:` | Console log for betting |
| `AFD: Bet button not found` | Console log for UI scraping |
| `AFD: Confirm button not found` | Console log for UI scraping |

---

## 7. Architecture Notes

- **State**: Likely `StatefulWidget`/`State` pattern with `PredictionPanelState`
- **Network**: `http` package with `BotService` as service layer
- **Storage**: `shared_preferences` for local persistence
- **Wake lock**: `wakelock_plus` keeps screen on during active sessions
- **WebView**: `webview_flutter` loads external URLs inline
- **Theming**: `google_fonts` with Roboto; Material Design 3
- **Entry**: `main.dart` → `AFD` → splash → main screen → tabs
- **Build path artifact**: `file:///workspaces/PAPAHU/AFD_organization/.dart_tool/...` (original dev path)

---

## 8. Build & Toolchain

- Kotlin Android Plugin: 2.3.20
- Gradle: 9.1.0
- Java source/target compatibility: 17
- Build system: Gradle
- AOT compiled Dart snapshots (no JIT symbols)
- Release mode (no debug symbols, stripped)

---

## 9. Files to Rebuild

```
replica/
├── recon.md              # This file
├── features.csv          # Feature inventory
├── android/
│   ├── AndroidManifest.xml
│   └── app/
│       └── src/
│           └── main/
│               └── AndroidManifest.xml
├── lib/
│   ├── main.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── main_screen.dart
│   │   ├── home_tab.dart
│   │   ├── maintenance_screen.dart
│   │   └── webview_screen.dart
│   ├── services/
│   │   └── bot_service.dart
│   └── widgets/
│       └── prediction_panel.dart
├── pubspec.yaml
└── analysis/
    └── strings.txt
```