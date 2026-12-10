import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/app_theme.dart';
import '../features/splash/splash_gate.dart';
import '../features/update/update_gate.dart';
import 'app_gate.dart';

class BusinessApp extends StatelessWidget {
  const BusinessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khatazo',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('bn', 'BD'),
      supportedLocales: const [Locale('bn', 'BD')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const SplashGate(child: UpdateGate(child: AppGate())),
    );
  }
}
