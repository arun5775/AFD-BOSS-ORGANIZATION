import 'package:flutter/material.dart';
import '../screens/splash_screen.dart';
import '../screens/main_screen.dart';
import '../screens/home_tab.dart';
import '../screens/maintenance_screen.dart';
import '../screens/webview_screen.dart';

final appRoutes = <String, WidgetBuilder>{
  '/splash': (_) => const SplashScreen(),
  '/main': (_) => const MainScreen(),
  '/home': (_) => const HomeTab(),
  '/maintenance': (_) => const MaintenanceScreen(),
  '/webview': (_) => const WebViewScreen(),
};