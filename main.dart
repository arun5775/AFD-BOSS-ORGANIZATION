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
  runApp(AFD(initialToken: lastToken));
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