import 'package:flutter/material.dart';
import 'core/router.dart';
import 'screens/main_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TkgFuturisticApp());
}

class TkgFuturisticApp extends StatelessWidget {
  const TkgFuturisticApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TKG Futuristic V5',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      routes: appRoutes,
      home: const MainScreen(),
    );
  }
}
