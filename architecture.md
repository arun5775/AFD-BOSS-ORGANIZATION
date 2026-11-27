# AFD BOSS ORGANIZATION — Architecture Specification

> Technical architecture for rebuilding the app from recon data.

---

## 1. High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Flutter App (Dart)                        │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │   Screens    │  │  Widgets     │  │     Services         │  │
│  ├──────────────┤  ├──────────────┤  ├──────────────────────┤  │
│  │ SplashScreen │  │PredictionPanel│ │   BotService        │  │
│  │ MainScreen   │  │              │  │   - HTTP client     │  │
│  │ HomeTab      │  │              │  │   - Auth/token mgmt │  │
│  │ Maintenance  │  │              │  │   - Device info     │  │
│  │ WebView      │  │              │  │   - Wake lock       │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│                    Platform Channels (Pigeon/JNI)               │
├─────────────────────────────────────────────────────────────────┤
│  Android (Kotlin)  │  iOS (Swift)  │  Web (JS)  │  Desktop     │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Module Specifications

### 2.1 Core Module: `lib/main.dart`

```dart
// Entry point
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeServices(); // Wake lock, prefs, device info
  runApp(const AFD());
}

class AFD extends StatelessWidget {
  const AFD({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AFD BOSS ORGANIZATION',
    theme: _buildTheme(), // Google Fonts Roboto, Material 3
    home: const SplashScreen(),
    routes: _appRoutes,
  );
}
```

**Responsibilities**:
- App initialization (wake lock, shared preferences, device info)
- Theme configuration (Google Fonts + Material 3)
- Route registration
- Global error handling

---

### 2.2 Screen Module: `lib/screens/`

| File | Class | Responsibility | Navigation |
|------|-------|----------------|------------|
| `splash_screen.dart` | `SplashScreen` | Branding, init checks, auto-navigate | → `MainScreen` or `MaintenanceScreen` |
| `main_screen.dart` | `MainScreen` | Bottom nav shell, tab state | Hosts `HomeTab`, `WebViewScreen` |
| `home_tab.dart` | `HomeTab` | Dashboard, prediction entry, status | → `PredictionPanel` (inline) |
| `maintenance_screen.dart` | `MaintenanceScreen` | Full-screen maintenance overlay | Blocks all navigation |
| `webview_screen.dart` | `WebViewScreen` | Embedded browser for external URLs | Standalone, back-button handling |

**Navigation Flow**:
```
SplashScreen
    │
    ├─[maintenance mode]──→ MaintenanceScreen
    │
    └─[normal]──→ MainScreen
                     │
                     ├─[HomeTab]──→ PredictionPanel (embedded)
                     │
                     └─[WebView]──→ WebViewScreen
```

---

### 2.3 Widget Module: `lib/widgets/`

#### `prediction_panel.dart` — Core Feature

```dart
class PredictionPanel extends StatefulWidget {
  const PredictionPanel({super.key});
  @override
  State<PredictionPanel> createState() => _PredictionPanelState();
}

class _PredictionPanelState extends State<PredictionPanel> {
  // State
  PredictionStatus _status = PredictionStatus.idle;
  PredictionResult? _result;
  String? _error;
  
  // Services
  final BotService _botService = BotService.instance;
  
  // Wake lock
  late final WakeLock _wakeLock;
  
  // UI States: idle → calibrating → connecting → optimizing → result/error
}
```

**State Machine**:
```
IDLE
  │
  ├─[start]──→ CALIBRATING ("CALIBRATING PREDICTION MATRIX...")
  │                │
  │                └─[progress]──→ CONNECTING ("CONNECTING TO QUANTUM SERVER...")
  │                                     │
  │                                     └─[progress]──→ OPTIMIZING ("Optimizing prediction algorithms...")
  │                                                          │
  │                                                          ├─[success]──→ RESULT (show prediction)
  │                                                          │
  │                                                          └─[error]──→ ERROR (show retry)
  │
  └─[maintenance]──→ MAINTENANCE (blocked)
```

**Key UI Strings** (from recon):
- `AI PREDICTION ENGINE` — Header
- `CALIBRATING PREDICTION MATRIX...` — Calibrating state
- `CONNECTING TO QUANTUM SERVER...` — Connecting state
- `Optimizing prediction algorithms...` — Optimizing state
- `Initializing quantum processors...` — Init state

**Bet Placement** (console logs indicate web scraping):
```dart
// Console logs found in binary:
// "AFD: Bet placed: <numbers>"
// "AFD: Bet button not found for <game>"
// "AFD: Confirm button not found"
// "AFD_BET_EXECUTED" — success marker
```

---

### 2.4 Service Module: `lib/services/`

#### `bot_service.dart` — Singleton Service

```dart
class BotService {
  static final BotService instance = BotService._();
  BotService._();
  
  // Config
  static const String _baseUrl = 'https://AFD.AFD.online';
  static const String _settingsEndpoint = '/settings.json';
  static const String _usersEndpoint = '/users.json';
  
  // HTTP
  final http.Client _client = http.Client();
  String? _authToken;
  DeviceInfo? _deviceInfo;
  
  // Methods
  Future<AppSettings> fetchSettings();
  Future<UserData> fetchUserData();
  Future<PredictionResult> requestPrediction(PredictionRequest req);
  Future<bool> placeBet(BetRequest bet);
  Future<void> initialize();
}
```

**Endpoints** (from recon):
| Endpoint | Method | Purpose |
|----------|--------|---------|
| `GET /settings.json` | GET | App config, feature flags, maintenance status |
| `GET /users.json` | GET | User data, auth tokens, preferences |
| `POST /api/predict` | POST | Request prediction (inferred) |
| `POST /api/bet` | POST | Place bet (inferred from logs) |

**Security**:
- SHA-256 hashing for request signing (`crypto` package)
- Device fingerprinting via `device_info_plus`
- Token storage in `shared_preferences`

---

### 2.5 Platform Integration

| Feature | Android Implementation | iOS Implementation |
|---------|------------------------|--------------------|
| Wake Lock | `wakelock_plus` (PowerManager) | `wakelock_plus` (UIApplication.isIdleTimerDisabled) |
| WebView | `webview_flutter_android` (WebView) | `webview_flutter_wkwebview` (WKWebView) |
| Device Info | `device_info_plus_android` | `device_info_plus_ios` |
| Shared Prefs | `shared_preferences_android` | `shared_preferences_ios` |
| URL Launcher | `url_launcher_android` (Intent) | `url_launcher_ios` (UIApplication.openURL) |

---

## 3. Data Models

```dart
// lib/models/app_settings.dart
class AppSettings {
  final bool maintenanceMode;
  final String maintenanceMessage;
  final String quantumServerUrl;
  final int predictionTimeoutMs;
  final Map<String, dynamic> featureFlags;
}

// lib/models/user_data.dart
class UserData {
  final String userId;
  final String authToken;
  final String displayName;
  final Map<String, dynamic> preferences;
  final List<BetHistory> betHistory;
}

// lib/models/prediction.dart
class PredictionRequest {
  final String gameType;
  final Map<String, dynamic> parameters;
  final String deviceFingerprint;
}

class PredictionResult {
  final String predictionId;
  final List<int> numbers;
  final double confidence;
  final DateTime expiresAt;
  final String algorithmVersion;
}

class BetRequest {
  final String predictionId;
  final List<int> numbers;
  final double amount;
}

class BetResult {
  final bool success;
  final String transactionId;
  final String message; // "AFD_BET_EXECUTED"
}
```

---

## 4. State Management Strategy

| Scope | Solution |
|-------|----------|
| App-level (theme, auth, maintenance) | `InheritedWidget` / `Provider` / `Riverpod` |
| Screen-level (navigation, tabs) | `StatefulWidget` + `PageController` |
| Feature-level (prediction panel) | `StatefulWidget` with explicit state machine |
| Persistent (prefs, tokens) | `shared_preferences` + service singleton |

**Recommendation**: Use `flutter_riverpod` for clean separation:
```dart
// providers.dart
final botServiceProvider = Provider((ref) => BotService.instance);
final settingsProvider = FutureProvider((ref) => ref.watch(botServiceProvider).fetchSettings());
final maintenanceProvider = Provider((ref) => ref.watch(settingsProvider).value?.maintenanceMode ?? false);
```

---

## 5. Theme & Styling

```dart
// lib/theme/app_theme.dart
ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6C63FF), // Quantum purple
    brightness: Brightness.dark,
  ),
  textTheme: GoogleFonts.robotoTextTheme(), // google_fonts
  scaffoldBackgroundColor: const Color(0xFF0A0A0F),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
  ),
);
```

---

## 6. Build Configuration

### `pubspec.yaml`
```yaml
name: AFD_organization
description: AFD BOSS ORGANIZATION Prediction App
version: 1.0.0+16

environment:
  sdk: '>=3.2.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  wakelock_plus: ^1.2.0
  webview_flutter: ^4.4.0
  url_launcher: ^6.2.0
  http: ^1.2.0
  shared_preferences: ^2.2.0
  device_info_plus: ^10.0.0
  path_provider: ^2.1.0
  google_fonts: ^6.1.0
  crypto: ^3.0.0
  path: ^1.9.0
  vector_math: ^2.1.0
  flutter_riverpod: ^2.4.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/images/
    - assets/fonts/
```

### Android `build.gradle.kts`
```kotlin
android {
    namespace = "com.AFD"
    compileSdk = 34
    
    defaultConfig {
        applicationId = "com.AFD"
        minSdk = 23
        targetSdk = 34
        versionCode = 16
        versionName = "1.0.0"
    }
    
    kotlinOptions {
        jvmTarget = "17"
    }
}
```

---

## 7. Network Layer

```dart
// lib/services/api_client.dart
class ApiClient {
  final http.Client _client;
  final String _baseUrl;
  final BotService _botService;
  
  Future<T> get<T>(String path, T Function(dynamic) parser);
  Future<T> post<T>(String path, Map<String, dynamic> body, T Function(dynamic) parser);
  
  // Interceptors
  void _addAuthHeaders(http.BaseRequest req);
  void _addDeviceHeaders(http.BaseRequest req);
  String _signRequest(String payload); // SHA-256
}
```

---

## 8. Error Handling & Logging

```dart
// lib/core/errors.dart
sealed class AppError {
  const AppError(this.message);
  final String message;
}

class NetworkError extends AppError { ... }
class AuthError extends AppError { ... }
class MaintenanceError extends AppError { ... }
class PredictionError extends AppError { ... }
class BetPlacementError extends AppError { ... }
```

**Logging**: Use `dart:developer` + `flutter/foundation.dart` for console logs matching binary:
```dart
// Matches binary strings:
log('AFD: Bet placed: $numbers');
log('AFD: Bet button not found for $gameType');
log('AFD: Confirm button not found');
log('AFD_BET_EXECUTED');
```

---

## 9. Testing Strategy

| Layer | Tool | Coverage Target |
|-------|------|-----------------|
| Unit (services, models) | `flutter_test` + `mocktail` | 80% |
| Widget (screens, panels) | `flutter_test` | 70% |
| Integration (flows) | `integration_test` | Critical paths |
| Golden (UI) | `golden_toolkit` | Key screens |

---

## 10. Deployment Checklist

- [ ] Flutter 3.22+ / Dart 3.4+
- [ ] Android: `minSdk 23`, `targetSdk 34`, `compileSdk 34`
- [ ] iOS: `iOS 13.0+`, `Xcode 15+`
- [ ] Signing: Release keystore for `com.AFD`
- [ ] Network Security Config: Allow `AFD.AFD.online`
- [ ] ProGuard/R8: Keep Flutter symbols, obfuscate Dart
- [ ] App Bundle: `.aab` for Play Store
- [ ] Version: `1.0.0+16` (matches original)

---

## 11. Rebuild Priority Order

1. **Foundation**: `pubspec.yaml`, `main.dart`, theme, routing
2. **Services**: `BotService`, `ApiClient`, `SharedPreferences` wrapper
3. **Screens**: `SplashScreen` → `MainScreen` → `MaintenanceScreen`
4. **Core Feature**: `HomeTab` + `PredictionPanel` (state machine)
5. **WebView**: `WebViewScreen` + URL launcher
6. **Polish**: Animations, error states, loading skeletons
7. **Testing**: Unit → Widget → Integration
8. **Release**: Sign, bundle, verify endpoints

---

## 12. Known Binary Artifacts to Match

| Binary String | Implementation Target |
|---------------|----------------------|
| `AFD` | `class AFD` in `main.dart` |
| `PredictionPanel` / `_PredictionPanelState` | `PredictionPanel` widget |
| `BotService` | `BotService` singleton |
| `SplashScreen`, `MainScreen`, `HomeTab`, `MaintenanceScreen`, `WebViewScreen` | Screen classes |
| `CHECKING SERVER ACCESS...` | Settings fetch loading state |
| `CONNECTING TO QUANTUM SERVER...` | Prediction API call state |
| `CALIBRATING PREDICTION MATRIX...` | Prediction init animation |
| `Optimizing prediction algorithms...` | Prediction processing state |
| `SYSTEM MAINTENANCE` | `MaintenanceScreen` title |
| `https://AFD.AFD.online/settings.json` | `BotService.fetchSettings()` |
| `https://AFD.AFD.online/users.json` | `BotService.fetchUserData()` |
| `https://t.me/AFD` | `WebViewScreen` or `url_launcher` |
| `AFD_BET_EXECUTED` | Bet success callback |