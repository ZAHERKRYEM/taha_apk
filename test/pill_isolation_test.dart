// عزل مشكلة الإيماءات: هل يستجيب StatusPills وحده لللمس؟
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:taha_teacher_app/models.dart';
import 'package:taha_teacher_app/widgets/status_pills.dart';

void main() {
  testWidgets('لمس زر الحالة يستدعى الاستدعاء الراجع', (tester) async {
    AttStatus? received;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: StatusPills(current: null, onSelect: (s) => received = s),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حاضر'));
    await tester.pumpAndSettle();

    expect(received, AttStatus.present);
  });
}
