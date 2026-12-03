// اختبار تفاعل الحضور: لمس «حاضر» يحدّث العدّاد فوراً (نفس pipeline الإيماءات الفعلي).
//
// ملاحظة: وضع التجربة (DemoApi) يستعمل Future.delayed — في اختبارات الويجت المؤقتات
// وهمية تُضخّ صراحةً بـ tester.pump، لذلك نستخدم مضخات زمنية بدل pumpAndSettle.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:taha_teacher_app/screens/home_shell.dart';
import 'package:taha_teacher_app/session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'taha_demo': true});

  // «حاضر» في الشجرة بالترتيب: (0) بطاقة عدّاد الملخص (ليست زراً)،
  // (1) زر الأستاذ، (2) زر الطالب الأول…
  testWidgets('لمس «حاضر» على الطالب الأول يرفع العدّاد إلى 1', (tester) async {
    final session = Session();
    await session.load();

    await tester.pumpWidget(MaterialApp(
      // نفس لفّ الاتجاه في main.dart: الواجهة كلها RTL
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: HomeShell(session: session),
    ));
    await tester.pump(const Duration(milliseconds: 600));   // تحميل بيانات التجربة
    await tester.pumpAndSettle();

    expect(find.text('1'), findsNothing);                    // كل العدّادات أصفار

    await tester.tap(find.text('حاضر').at(2));               // الطالب الأول (0: العدّاد، 1: الأستاذ، 2: أول طالب)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));    // إتمام حفظ التجربة
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);                  // عدّاد الحاضر = 1
  });

  testWidgets('تبديل التبويب إلى الإحصائيات يعرض بطاقة نسبة الحضور', (tester) async {
    final session = Session();
    await session.load();

    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: HomeShell(session: session),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('الإحصائيات'));
    await tester.pump(const Duration(milliseconds: 800));    // تحميل إحصائيات التجربة
    await tester.pumpAndSettle();

    expect(find.text('نسبة الحضور'), findsOneWidget);
    expect(find.text('أيام الدوام'), findsOneWidget);
  });
}
