import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';

void main() {
  runApp(const MozLanApp());
}

class MozLanApp extends StatelessWidget {
  const MozLanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MozLAN',
      debugShowCheckedModeBanner: false,
      
      // Localization
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fa', 'IR'), // Persian
        Locale('en', 'US'),
      ],
      locale: const Locale('fa', 'IR'), // Force Persian
      
      // Industrial Theme
      theme: MozTheme.darkTheme,
      
      home: const Scaffold(
        body: Center(
          child: Text('MozLAN Initialized'),
        ),
      ),
    );
  }
}
