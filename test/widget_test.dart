// اختبار دخان: واجهة الدخول تظهر ولا ينهار التطبيق.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:taha_teacher_app/screens/login_screen.dart';
import 'package:taha_teacher_app/session.dart';
import 'package:taha_teacher_app/theme.dart';

void main() {
  testWidgets('شاشة الدخول: العنوان وحقل المعرّف وزر الدخول', (tester) async {
    final session = Session();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: LoginScreen(session: session),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مسجد طه'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(find.text('دخول'), findsOneWidget);
    expect(find.text('تجربة التطبيق ببيانات وهمية'), findsOneWidget);
  });
}
