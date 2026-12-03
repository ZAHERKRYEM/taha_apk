import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'session.dart';
import 'theme.dart';

void main() {
  runApp(const TahaTeacherApp());
}

class TahaTeacherApp extends StatefulWidget {
  const TahaTeacherApp({super.key});

  @override
  State<TahaTeacherApp> createState() => _TahaTeacherAppState();
}

class _TahaTeacherAppState extends State<TahaTeacherApp> {
  final session = Session();
  bool ready = false;

  @override
  void initState() {
    super.initState();
    session.load().then((_) {
      if (mounted) setState(() => ready = true);
    });
  }

  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    return MaterialApp(
      title: 'مسجد طه — تطبيق الأساتذة',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: !ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)))
          : AnimatedBuilder(
              animation: session,
              builder: (context, child) =>
                  session.isLoggedIn ? HomeShell(session: session) : LoginScreen(session: session),
            ),
    );
  }
}
