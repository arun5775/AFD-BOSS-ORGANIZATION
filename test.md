# AFD BOSS ORGANIZATION — Test Specification

> Complete test plan and test files for rebuilding/validating the AFD BOSS ORGANIZATION replica app.

---

## 1. Test Strategy

| Layer | Tool | Coverage Target | Files |
|-------|------|-----------------|-------|
| Unit | `flutter_test` + `mocktail` | 80% | `test/unit/` |
| Widget | `flutter_test` | 70% | `test/widget/` |
| Integration | `integration_test` | Critical paths | `test/integration/` |
| Golden | `golden_toolkit` | Key screens | `test/widget/golden/` |

---

## 2. Unit Tests

### 2.1 Bot Service Tests (`test/unit/services/bot_service_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:AFD_organization/services/bot_service.dart';

class MockClient extends Mock implements http.Client {}

void main() {
  late BotService service;
  late MockClient client;

  setUp(() {
    client = MockClient();
    service = BotService();
  });

  test('fetchSettings returns parsed JSON', () async {
    when(() => client.get(any())).thenAnswer((_) async =>
      http.Response('{"maintenanceMode":false}', 200));

    final result = await service.fetchSettings();
    expect(result['maintenanceMode'], false);
  });

  test('placeBet returns true on executed response', () async {
    when(() => client.post(any(), body: anyNamed('body')))
        .thenAnswer((_) async => http.Response('{"executed":true}', 200));

    final result = await service.placeBet({});
    expect(result, true);
  });

  test('placeBet returns false on non-200', () async {
    when(() => client.post(any(), body: anyNamed('body')))
        .thenAnswer((_) async => http.Response('{}', 500));

    final result = await service.placeBet({});
    expect(result, false);
  });
}
```

### 2.2 API Client Tests (`test/unit/services/api_client_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:AFD_organization/services/api_client.dart';

class MockClient extends Mock implements http.Client {}

void main() {
  late ApiClient client;
  late MockClient mockHttp;

  setUp(() {
    mockHttp = MockClient();
    client = ApiClient();
  });

  test('get returns parsed JSON', () async {
    when(() => mockHttp.get(any())).thenAnswer((_) async =>
      http.Response('{"key":"value"}', 200));

    final result = await client.get('/path');
    expect(result['key'], 'value');
  });

  test('get throws on non-200', () async {
    when(() => mockHttp.get(any())).thenAnswer((_) async =>
      http.Response('{}', 404));

    expect(() => client.get('/path'), throwsA(isA<Exception>()));
  });
}
```

### 2.3 Model Tests (`test/unit/models/prediction_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:AFD_organization/models/prediction.dart';

void main() {
  group('PredictionResult', () {
    test('creates instance with all fields', () {
      final result = PredictionResult(
        predictionId: 'pred_123',
        numbers: [28, 35, 42],
        confidence: 94.2,
        expiresAt: DateTime(2026, 11, 26),
        algorithmVersion: 'quantum_v2.3.0',
      );

      expect(result.predictionId, 'pred_123');
      expect(result.numbers, [28, 35, 42]);
      expect(result.confidence, 94.2);
      expect(result.algorithmVersion, 'quantum_v2.3.0');
    });

    test('expiresInHours calculates correctly', () {
      final now = DateTime.now();
      final result = PredictionResult(
        predictionId: 'p1',
        numbers: [1, 2, 3],
        confidence: 50.0,
        expiresAt: now.add(const Duration(hours: 5)),
        algorithmVersion: 'v1',
      );

      expect(result.expiresInHours, 5);
    });
  });
}
```

---

## 3. Widget Tests

### 3.1 Prediction Panel States (`test/widget/prediction_panel_test.dart`)

Tests all 6 states:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:AFD_organization/widgets/prediction_panel.dart';

void main() {
  testWidgets('renders idle state', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PredictionPanel(onPredictionComplete: (_) {}),
    ));
    expect(find.text('AI PREDICTION ENGINE'), findsOneWidget);
  });

  testWidgets('transitions calibrating → connecting → optimizing → result', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PredictionPanel(onPredictionComplete: (_) {}),
    ));
    await tester.tap(find.text('START PREDICTION'));
    await tester.pumpAndSettle(const Duration(seconds: 11));
    expect(find.text('CALIBRATING PREDICTION MATRIX...'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('CONNECTING TO QUANTUM SERVER...'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Optimizing prediction algorithms...'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('PREDICTION GENERATED'), findsOneWidget);
  });

  testWidgets('shows AFD_BET_EXECUTED snackbar on successful bet', (tester) async {
    // Mock BotService to return true
    await tester.pumpWidget(const MaterialApp(
      home: PredictionPanel(onPredictionComplete: (_) {}),
    ));
    await tester.tap(find.text('START PREDICTION'));
    await tester.pumpAndSettle(const Duration(seconds: 10));
    await tester.tap(find.text('PLACE BET'));
    await tester.pumpAndSettle();
    expect(find.text('AFD_BET_EXECUTED'), findsOneWidget);
  });
}
```

### 3.2 Maintenance Screen Test (`test/widget/maintenance_screen_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:AFD_organization/screens/maintenance_screen.dart';

void main() {
  testWidgets('shows maintenance title', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MaintenanceScreen(),
    ));
    expect(find.text('SYSTEM MAINTENANCE'), findsOneWidget);
    expect(find.text('Our quantum servers are being upgraded'), findsOneWidget);
  });
}
```

### 3.3 Splash Screen Test (`test/widget/splash_screen_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:AFD_organization/screens/splash_screen.dart';

void main() {
  testWidgets('shows app name and checking message', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SplashScreen(),
    ));
    expect(find.text('AFD BOSS ORGANIZATION'), findsOneWidget);
    expect(find.text('CHECKING SERVER ACCESS...'), findsOneWidget);
  });
}
```

### 3.4 Additional Screen Tests

- `test/widget/home_tab_test.dart` — Dashboard rendering, prediction entry
- `test/widget/main_screen_test.dart` — Bottom navigation, tab switching
- `test/widget/webview_screen_test.dart` — WebView loading, URL bar

---

## 4. Integration Tests

### 4.1 Full Prediction Flow (`test/integration/prediction_flow_test.dart`)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('end-to-end prediction + bet flow', (tester) async {
    await tester.pumpWidget(const AFD());
    await tester.pumpAndSettle();

    // Navigate to prediction
    await tester.tap(find.text('START PREDICTION'));
    await tester.pumpAndSettle(const Duration(seconds: 11));

    // Verify states
    expect(find.text('CALIBRATING PREDICTION MATRIX...'), findsOneWidget);
    expect(find.text('CONNECTING TO QUANTUM SERVER...'), findsOneWidget);
    expect(find.text('Optimizing prediction algorithms...'), findsOneWidget);
    expect(find.text('PREDICTION GENERATED'), findsOneWidget);

    // Place bet
    await tester.tap(find.text('PLACE BET'));
    await tester.pumpAndSettle();

    // Verify success
    expect(find.text('AFD_BET_EXECUTED'), findsOneWidget);
  });
}
```

### 4.2 Maintenance Blocking Flow (`test/integration/maintenance_flow_test.dart`)

Tests that maintenance mode blocks predictions:
- Start app with `maintenanceMode: true`
- Verify MaintenanceScreen appears
- Verify prediction is blocked

### 4.3 WebView Flow (`test/integration/webview_flow_test.dart`)

- Open WebViewScreen
- Verify URL loads
- Verify bet button triggers BotService.placeBet

---

## 5. Golden Tests (UI Snapshot)

### 5.1 Theme Snapshot (`test/widget/golden/theme_golden_test.dart`)

- Verify dark theme colors match spec (`#0A0A0F`, `#6C63FF`, etc.)
- Verify Roboto typography applied

### 5.2 Prediction Panel Golden (`test/widget/golden/prediction_panel_golden_test.dart`)

Snapshot all 6 states:
1. Idle
2. Calibrating
3. Connecting
4. Optimizing
5. Result
6. Error

---

## 6. Test Helpers

### 6.1 Mock Bot Service (`test/helpers/mock_bot_service.dart`)

```dart
import 'package:mocktail/mocktail.dart';
import 'package:AFD_organization/services/bot_service.dart';

class MockBotService extends Mock implements BotService {
  @override
  Future<Map<String, dynamic>> fetchSettings() async =>
      {'maintenanceMode': false};

  @override
  Future<bool> placeBet(Map<String, dynamic> data) async => true;
}
```

---

## 7. Mocking Strategy

| Dependency | Mock Approach |
|------------|---------------|
| `http.Client` | `mocktail` - MockHttpClient |
| `SharedPreferences` | `shared_preferences` test override |
| `DeviceInfoPlugin` | `mocktail` - MockDeviceInfoPlugin |
| `WakelockPlus` | `mocktail` - MockWakeLock |
| `WebViewController` | Not unit-testable; test at integration level |

---

## 8. Test Data Fixtures

```dart
const mockSettings = {
  'maintenanceMode': false,
  'maintenanceMessage': 'Our quantum servers are being upgraded',
  'predictionTimeoutMs': 30000,
  'featureFlags': {'aiPredictions': true, 'liveBets': true},
};

const mockUserData = {
  'userId': 'user_123',
  'authToken': 'token_abc',
  'displayName': 'Test User',
  'preferences': {'notifications': true},
  'betHistory': [],
};

const mockPredictionResponse = {
  'predictionId': 'pred_456',
  'numbers': [28, 35, 42],
  'confidence': 94.2,
  'expiresAt': '2026-11-26T00:00:00Z',
  'algorithmVersion': 'quantum_v2.3.0',
};

const mockBetSuccess = {
  'executed': true,
  'transactionId': 'txn_789',
};
```

---

## 9. CI Configuration

### 9.1 GitHub Actions (`.github/workflows/test.yml`)

```yaml
name: Tests
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.22.0'
      - run: flutter pub get
      - run: flutter test
      - run: flutter analyze

  integration_test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.22.0'
      - run: flutter pub get
      - name: Start emulator
        run: |
          flutter emulators --launch pixel_4
          flutter devices
      - run: flutter test integration_test/
```

### 9.2 Fastlane (`fastlane/Fastfile`)

```ruby
lane :test do
  flutter_test
end

lane :beta do
  flutter_test
  build_android_app(task: "assembleRelease", build_type: "Release")
end
```

---

## 10. Acceptance Criteria

| Test | Pass Condition |
|------|---------------|
| Unit: BotService fetchSettings | Returns `{'maintenanceMode': false}` on 200 |
| Unit: BotService placeBet | Returns `true` on `{"executed":true}` |
| Unit: PredictionResult expiresInHours | Calculates hours correctly |
| Widget: PredictionPanel idle | Shows "AI PREDICTION ENGINE" |
| Widget: PredictionPanel flow | All 6 states render in order |
| Widget: PredictionPanel bet success | Shows "AFD_BET_EXECUTED" snackbar |
| Widget: MaintenanceScreen | Shows "SYSTEM MAINTENANCE" title |
| Widget: SplashScreen | Shows "AFD BOSS ORGANIZATION" + "CHECKING SERVER ACCESS..." |
| Integration: Prediction flow | End-to-end bet succeeds |
| Integration: Maintenance | Prediction blocked in maintenance mode |
| Integration: WebView | URL loads, bet triggers BotService |
| Golden: Theme | Colors match design tokens |
| Golden: PredictionPanel | All 6 state snapshots match |

---

## 11. Test Directory Structure

```
test/
├── unit/
│   ├── services/
│   │   ├── bot_service_test.dart
│   │   └── api_client_test.dart
│   └── models/
│       └── prediction_test.dart
├── widget/
│   ├── prediction_panel_test.dart
│   ├── maintenance_screen_test.dart
│   ├── splash_screen_test.dart
│   ├── home_tab_test.dart
│   ├── main_screen_test.dart
│   ├── webview_screen_test.dart
│   └── golden/
│       ├── theme_golden_test.dart
│       └── prediction_panel_golden_test.dart
├── integration/
│   ├── prediction_flow_test.dart
│   ├── maintenance_flow_test.dart
│   └── webview_flow_test.dart
└── helpers/
    └── mock_bot_service.dart
```

---

## 12. Test Execution Order

```bash
# 1. Static analysis
flutter analyze

# 2. Unit tests (fast)
flutter test test/unit/

# 3. Widget tests
flutter test test/widget/

# 4. Golden tests (local only)
flutter test test/widget/golden/

# 5. Integration tests (requires device)
flutter test integration_test/
```

### All Tests
```bash
flutter test
```

### Specific Categories
```bash
# Unit only
flutter test test/unit/

# Widget only
flutter test test/widget/

# Integration only
flutter test test/integration/

# Golden tests (requires environment flag)
flutter test test/widget/golden/ --update-goldens

# Analyze
flutter analyze
```

---

## 13. Quality Gates

- [ ] `flutter analyze` passes (0 issues)
- [ ] Unit test coverage ≥ 80%
- [ ] All widget tests pass
- [ ] Golden tests match baselines
- [ ] Integration test passes on device
- [ ] No flaky tests

---

## 14. Cross-References

- `replica/architecture.md` — Module interfaces being tested
- `replica/build.md` — Source files under test
- `replica/design.md` — UI states under test
- `replica/backend.md` — Backend endpoints under test
- `replica/features.csv` — Feature coverage mapping