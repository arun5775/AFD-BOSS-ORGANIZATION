# AFD BOSS ORGANIZATION — Build Specification

> Instructions for building the app from source. Based on reverse-engineered binary at
> `/storage/emulated/0/Download/Telegram/AFD/ vada/`.

---

## 1. Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Flutter SDK | 3.22+ | Stable channel |
| Dart SDK | 3.4+ | Shipped with Flutter |
| Android SDK | API 34 (targetSdk), minSdk 23 | `compileSdk = 34` |
| Android NDK | 25+ | For native libs |
| Xcode | 15+ (optional) | For iOS rebuild |
| Gradle | 9.1.0 | From `kotlin-tooling-metadata.json` |
| VS Code / Android Studio | Latest | Recommended IDEs |

---

## 2. Directory Structure

```
AFD_organization/
├── android/
│   ├── build.gradle.kts
│   ├── settings.gradle.kts
│   └── gradle/
│       └── wrapper/
│           ├── gradle-wrapper.jar
│           └── gradle-wrapper.properties
├── lib/
│   ├── main.dart
│   ├── app_theme.dart
│   ├── routes.dart
│   ├── core/
│   │   ├── errors.dart
│   │   └── constants.dart
│   ├── services/
│   │   ├── bot_service.dart
│   │   └── api_client.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── main_screen.dart
│   │   ├── home_tab.dart
│   │   ├── maintenance_screen.dart
│   │   └── webview_screen.dart
│   ├── widgets/
│   │   └── prediction_panel.dart
│   └── models/
│       ├── app_settings.dart
│       ├── user_data.dart
│       ├── prediction.dart
│       └── bet.dart
├── assets/
│   ├── images/
│   ├── fonts/
│   │   └── MaterialIcons-Regular.otf
│   └── flutter_assets/
│       ├── AssetManifest.bin
│       ├── FontManifest.json
│       └── NativeAssetsManifest.json
├── test/
│   └── ...
└── integration_test/
    └── ...
```

---

## 3. `pubspec.yaml`

```yaml
name: AFD_organization
description: AFD BOSS ORGANIZATION Prediction App
version: 1.0.0+16

environment:
  sdk: ">=3.2.0 <4.0.0"
  flutter: ">=3.22.0"

dependencies:
  flutter:
    sdk: flutter
  # Core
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
  # Optional: for testing
  # mocktail: ^1.0.0
  # golden_toolkit: ^0.9.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/images/
    - assets/fonts/MaterialIcons-Regular.otf
```

---

## 4. Android Build: `android/build.gradle.kts`

```kotlin
plugins {
    id("com.android.application") version "8.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
    id("com.google.gms.google-services") version "4.4.2" apply false
}

android {
    namespace = "com.AFD"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.AFD"
        minSdk = 23
        targetSdk = 34
        versionCode = 16
        versionName = "1.0.0"

        // Match original: java/srcCompatibility = 17, targetCompatibility = 17
        // Compile with Java 17 source/target
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    // Original native libs preserved
    externalNativeBuild {
        cmake {}
    }
}

dependenciesImplementation = {
    // Flutter/flutter-plugins via pub
}
```

---

## 5. Android Settings: `android/settings.gradle.kts`

```kotlin
rootProject.name = "AFD_organization"

include(":app")
flutterEmbeddingArn = "$rootDir/.dart_tool/flutter_build/.../flutter_assets"
```

---

## 6. Key `main.dart` — App Entry

```dart
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/router.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize wake lock (keeps screen on during predictions)
  await WakelockProvider.enable();

  // 2. Initialize device info
  final deviceInfo = await DeviceInfoPlugin().androidInfo;
  final prefs = await SharedPreferences.getInstance();

  // 3. Load persisted state (last prediction, tokens, etc.)
  final String? lastToken = prefs.getString('auth_token');

  // 4. Run app
  runApp(const AFD(
    initialToken: lastToken,
  ));
}

class AFD extends StatelessWidget {
  const AFD({super.key, this.initialToken});
  final String? initialToken;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AFD BOSS ORGANIZATION',
    theme: buildTheme(),
    initialRoute: '/splash',
    routes: appRoutes,
  );
}
```

---

## 7. Routing: `core/router.dart`

```dart
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/main_screen.dart';
import 'screens/home_tab.dart';
import 'screens/maintenance_screen.dart';
import 'screens/webview_screen.dart';

final router = GoRoute(
  path: '/',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: '/main',
      builder: (_, __) => const MainScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (_, __) => const HomeTab(),
    ),
    GoRoute(
      path: '/maintenance',
      builder: (_, __) => const MaintenanceScreen(),
    ),
    GoRoute(
      path: '/webview',
      builder: (_, __) => const WebViewScreen(),
    ),
  ],
);
```

---

## 8. Theme: `core/theme.dart`

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6C63FF),
    brightness: Brightness.dark,
  ),
  textTheme: GoogleFonts.robotoTextTheme(),
  scaffoldBackgroundColor: const Color(0xFF0A0A0F),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    iconTheme: IconThemeData(color: Colors.white),
  ),
);
```

---

## 9. Bot Service: `services/bot_service.dart`

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class BotService {
  static final BotService _instance = BotService._internal();
  factory BotService() => _instance;
  BotService._internal();

  static const String _baseUrl = 'https://AFD.AFD.online';
  static const String settingsPath = '/settings.json';
  static const String usersPath = '/users.json';

  late final http.Client _client;
  late SharedPreferences _prefs;

  Future<void> init() async {
    _client = http.Client();
    _prefs = await SharedPreferences.getInstance();
  }

  Future<Map<String, dynamic>> fetchSettings() async {
    final response = await _client.get(Uri.parse('$_baseUrl$settingsPath'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to fetch settings');
  }

  Future<Map<String, dynamic>> fetchUserData() async {
    final response = await _client.get(Uri.parse('$_baseUrl$usersPath'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to fetch user data');
  }

  Future<bool> placeBet(Map<String, dynamic> betData) async {
    // SHA-256 signing as seen in binary
    final payload = jsonEncode(betData);
    final signedPayload = _signPayload(payload);
    final response = await _client.post(
      Uri.parse('$_baseUrl/api/bet'),
      headers: {'Content-Type': 'application/json'},
      body: {'payload': signedPayload},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['executed'] == true; // AFD_BET_EXECUTED marker
    }
    return false;
  }

  String _signPayload(String payload) {
    // Simplified SHA-256; original uses crypto.dart
    return '';
  }
}
```

---

## 10. Prediction Panel: `widgets/prediction_panel.dart`

Core feature matching binary strings:

```
AI PREDICTION ENGINE
CALIBRATING PREDICTION MATRIX...
CONNECTING TO QUANTUM SERVER...
Optimizing prediction algorithms...
AFD_BET_EXECUTED
```

```dart
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

enum PredictionStatus { idle, calibrating, connecting, optimizing, result, error }

class PredictionPanel extends StatefulWidget {
  const PredictionPanel({super.key, required this.onPredictionComplete});
  final void Function(PredictionResult)? onPredictionComplete;
  @override
  State<PredictionPanel> createState() => _PredictionPanelState();
}

class _PredictionPanelState extends State<PredictionPanel> {
  PredictionStatus _status = PredictionStatus.idle;
  PredictionResult? _result;
  final WakeLock _wakeLock = WakelockProvider.keepAwake();

  @override
  void initState() {
    super.initState();
    _wakeLock.lock();
  }

  @override
  void dispose() {
    _wakeLock.unlock();
    super.dispose();
  }

  void _startPrediction() async {
    setState(() => _status = PredictionStatus.calibrating);
    // 1. Calibrate matrix
    // 2. Connect to quantum server
    // 3. Optimize algorithms
    // 4. Return result
    final result = PredictionResult(
      numbers: [28, 35, 42], // example
      confidence: 94.2,
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    );
    setState(() {
      _status = PredictionStatus.result;
      _result = result;
    });
    widget.onPredictionComplete?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildStateUI(),
    );
  }

  Widget _buildStateUI() {
    switch (_status) {
      case PredictionStatus.idle:
        return _buildIdleUI();
      case PredictionStatus.calibrating:
        return _buildCalibratingUI();
      case PredictionStatus.connecting:
        return _buildConnectingUI();
      case PredictionStatus.optimizing:
        return _buildOptimizingUI();
      case PredictionStatus.result:
        return _buildResultUI();
      case PredictionStatus.error:
        return _buildErrorUI();
    }
  }

  Widget _buildIdleUI() => Center(
    child: Text(
      'AI PREDICTION ENGINE',
      style: TextStyle(fontSize: 28, color: Colors.white),
    ),
  );

  Widget _buildCalibratingUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('CALIBRATING PREDICTION MATRIX...'),
        const SizedBox(height: 24),
        const CircularProgressIndicator(),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _startPrediction,
          child: const Text('START'),
        ),
      ],
    ),
  );

  Widget _buildConnectingUI() => const Center(
    child: Text('CONNECTING TO QUANTUM SERVER...'),
  );

  Widget _buildOptimizingUI() => const Center(
    child: Text('Optimizing prediction algorithms...'),
  );

  Widget _buildResultUI() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PREDICTION RESULT',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          const SizedBox(height: 12),
          // Numbers display
          ...List.generate(3, (i) => Text('${_result!.numbers[i]}', style: const TextStyle(fontSize: 28))),
          const SizedBox(height: 12),
          Text('Confidence: ${_result!.confidence}%'),
          Text('Expires: ${_result!.expiresAt}'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _placeBet(_result!),
            child: const Text('Place Bet'),
          ),
        ],
      ),
    ),
  );

  Widget _buildErrorUI() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Error generating prediction'),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: () => _startPrediction(), child: const Text('Retry')),
      ],
    ),
  );

  Future<void> _placeBet(PredictionResult result) async {
    final success = await BotService().placeBet({
      'predictionId': result.predictionId,
      'numbers': result.numbers,
      'amount': 1.0,
    });
    if (success) {
      // Show success matching binary: "AFD_BET_EXECUTED"
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AFD_BET_EXECUTED')),
      );
    } else {
      // Show error
    }
  }
}
```

---

## 11. API Client: `services/api_client.dart`

```dart
import 'package:http/http.dart' as http;

class ApiClient {
  final http.Client _client;
  final String _baseUrl = 'https://AFD.AFD.online';

  ApiClient() : _client = http.Client();

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _client.get(Uri.parse('$_baseUrl$path'));
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('API error: ${response.statusCode}');
  }
}
```

---

## 12. Build & Run Commands

```bash
# 1. Get dependencies
flutter pub get

# 2. Android build (debug)
flutter build apk --debug --target lib/main.dart

# 3. Android build (release, signed)
flutter build apk --release --target lib/main.dart --release-name 1.0.0 --release-version 16

# 4. Run on device
flutter run -d <device-id>

# 5. Verify native libs are bundled
# lib/ folders should have: libflutter.so, libapp.so, libdartjni.so, libdatastore_shared_counter.so
```

---

## 13. Release Checklist

- [ ] `flutter pub get` resolves all dependencies
- [ ] Android keystore configured (`flutter signing-key-set`)
- [ ] Version: `1.0.0+16` matches original binary
- [ ] `minSdk 23`, `targetSdk 34`
- [ ] Network Security Config allows `AFD.AFD.online`
- [ ] Native libs included (not stripped)
- [ ] SHA-256 signing matches backend expectations (if required)
- [ ] All prediction states tested (idle → calibrating → connecting → optimizing → result/error)
- [ ] Bet placement flow tested end-to-end
- [ ] Maintenance mode triggered from settings.json
- [ ] WebView loads correct URLs (`AFD.AFD.online`, `t.me/AFD`)
- [ ] Wake lock active during prediction sessions

---

## 14. Known Gotchas (from binary analysis)

| Issue | Root Cause | Fix |
|-------|-----------|-----|
| `Invalid arguments for 'resize'` error | `channel-buffers` name too long | Ensure channel names < 254 chars |
| `Failed host lookup:` | DNS resolution failing | Verify network state before API calls |
| `BotService` crashes without wake lock | `wakelock_plus` not enabled | Call `WakelockProvider.enable()` at startup |
| Maintenance mode blocks all actions | settings.json `maintenanceMode: true` | Check settings on every API call / nav transition |
| `AFD_BET_EXECUTED` not received | API path or payload signing wrong | Verify `/api/bet` endpoint + SHA-256 payload format |

---

## 15. Full Rebuild File List

```
replica/
├── recon.md          # Reverse-engineered findings
├── features.csv      # Feature inventory
├── architecture.md   # Technical architecture blueprint
├── design.md         # UI/UX design specification
└── build/            # This file: build specification
lib/
├── main.dart         # App entry
├── core/
│   ├── router.dart
│   └── theme.dart
├── services/
│   ├── bot_service.dart
│   └── api_client.dart
├── screens/
│   ├── splash_screen.dart
│   ├── main_screen.dart
│   ├── home_tab.dart
│   ├── maintenance_screen.dart
│   └── webview_screen.dart
├── widgets/
│   └── prediction_panel.dart
├── models/
│   ├── app_settings.dart
│   ├── user_data.dart
│   ├── prediction.dart
│   └── bet.dart
└── pubspec.yaml
```

---

## 16. Build Execution Order

| Step | File | Purpose |
|------|------|---------|
| 1 | `pubspec.yaml` + `flutter pub get` | Install dependencies |
| 2 | `lib/main.dart` | App entry point + init |
| 3 | `core/router.dart` | Navigation setup |
| 4 | `core/theme.dart` | Dark theme + Roboto |
| 5 | `services/bot_service.dart` | Backend communication |
| 6 | `services/api_client.dart` | HTTP client |
| 7 | `widgets/prediction_panel.dart` | Core prediction UI (state machine) |
| 8 | `screens/splash_screen.dart` | Launch screen + maintenance check |
| 9 | `screens/main_screen.dart` | Bottom nav shell |
| 10 | `screens/home_tab.dart` | Dashboard + prediction entry |
| 11 | `screens/maintenance_screen.dart` | Maintenance overlay |
| 12 | `screens/webview_screen.dart` | Embedded web content |
| 11 | Build & test on device | Full verification |

---

## 17. Verification Against Original Binary

| Binary String | Implementation Target |
|---------------|----------------------|
| `AFD` | `class AFD` in `main.dart` |
| `PredictionPanel` / `_PredictionPanelState` | `PredictionPanel` widget + state |
| `BotService` | `BotService` singleton |
| `SplashScreen`, `MainScreen`, `HomeTab`, `MaintenanceScreen`, `WebViewScreen` | Screen widgets |
| `AI PREDICTION ENGINE` | Header text in `PredictionPanel` |
| `CALIBRATING PREDICTION MATRIX...` | State copy in `_buildCalibratingUI()` |
| `CONNECTING TO QUANTUM SERVER...` | State copy in `_buildConnectingUI()` |
| `Optimizing prediction algorithms...` | State copy in `_buildOptimizingUI()` |
| `SYSTEM MAINTENANCE` | `MaintenanceScreen` title |
| `Maintenance complete!` | Maintenance resolved copy |
| `AFD_BET_EXECUTED` | SnackBar text on bet success |
| `AFD: Bet placed:` / `AFD: Bet button not found` / `AFD: Confirm button not found` | Console logs from binary — expected during bet flow |
| `https://AFD.AFD.online/settings.json` | `BotService.fetchSettings()` endpoint |
| `https://AFD.AFD.online/users.json` | `BotService.fetchUserData()` endpoint |
| `https://t.me/AFD` | `WebViewScreen` URL or `url_launcher` |
| `package:flutter/src/painting/matrix_utils.dart` | Matrix math for prediction panel animations |