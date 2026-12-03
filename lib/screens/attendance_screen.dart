import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/status_pills.dart';
import '../widgets/week_strip.dart';

/// الصفحة 2: حضور طلاب الحلقة — حفظ فوري عند اللمس (بلا زر حفظ) كما في الموقع.
class AttendanceScreen extends StatefulWidget {
  final Session session;

  const AttendanceScreen({super.key, required this.session});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late DateTime _date;
  StudentsSheet? _sheet;
  bool _loading = true;
  String? _error;
  final _queue = OfflineQueue();
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now();
    _load();
    _refreshPending();
  }

  Future<void> _refreshPending() async {
    _pending = await _queue.count();
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await widget.session.api.students(_iso(_date));
      if (mounted) setState(() => _sheet = s);
    } on ApiException catch (e) {
      _error = e.message;
      // عند رجوع الاتصال نحاول إرسال ما تعلّق سابقاً
      unawaited(_queue.flush(widget.session.api).then((_) => _refreshPending()));
    } catch (_) {
      _error = 'حدث خطأ غير متوقع.';
    }
    if (mounted) setState(() => _loading = false);
  }

  /// حفظ فوري: تحديث متفائل للواجهة ثم إرسال، وعند الفشل يُضاف للطابور المحلي
  Future<void> _setStatus(StudentRow row, AttStatus status) async {
    if (row.status == status) return;
    setState(() => _sheet!.students[_sheet!.students.indexWhere((s) => s.id == row.id)] = row.copyWith(status: status));

    final op = {'date': _sheet!.date, 'student_id': row.id, 'status': status.value};
    try {
      await widget.session.api.saveAttendance(_sheet!.date, [(studentId: row.id, status: status)]);
      if (widget.session.demo) return;
      unawaited(_queue.flush(widget.session.api).then((_) => _refreshPending()));
    } on ApiException {
      await _queue.push(op);
      await _refreshPending();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('لا يوجد اتصال — حُفظت الحالة محلياً وستُرسل تلقائياً.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الحفظ، حاول مجدداً.')));
      }
    }
  }

  Future<void> _setTeacherStatus(TeacherInfo teacher, AttStatus status) async {
    // تحديث متفائل للواجهة ثم إرسال (بنفس منطق الحفظ الفوري للطلاب)
    setState(() => _sheet!.teacher = TeacherInfo(id: teacher.id, name: teacher.name, status: status));
    try {
      await widget.session.api.saveTeacherAttendance(_sheet!.date, status);
    } on ApiException {
      await _queue.push({'date': _sheet!.date, 'kind': 'teacher', 'status': status.value});
      await _refreshPending();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('لا يوجد اتصال — حُفظت الحالة محلياً وستُرسل تلقائياً.'),
        ));
      }
    }
  }

  void _shiftDate(int days) {
    setState(() => _date = _date.add(Duration(days: days)));
    _load();
  }

  String _prettyDate(String iso) {
    final d = DateTime.parse(iso);
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    const weekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    final wd = weekdays[d.weekday - 1];
    return '$wd ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final sheet = _sheet;
    if (_loading && sheet == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null && sheet == null) {
      return ListView(children: [
        const SizedBox(height: 80),
        Icon(Icons.wifi_off_rounded, size: 44, color: AppColors.muted.withValues(alpha: .7)),
        Center(child: Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: AppColors.muted)))),
        TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
      ]);
    }
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _bodyChildren(sheet!)),
    );
  }

  List<Widget> _bodyChildren(StudentsSheet sheet) {
    final today = _iso(DateTime.now()) == sheet.date;
    final children = <Widget>[
        // ── شريط التاريخ ──
        Row(
          children: [
            _NavArrow(icon: Icons.chevron_right_rounded, onTap: () => _shiftDate(-1)),
            Expanded(
              child: GestureDetector(
                onTap: () => _pickDate(),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.accentLight),
                  ),
                  child: Column(children: [
                    Text(_prettyDate(sheet.date),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.ink)),
                    if (!today)
                      const Text('اليوم: اضغط للعودة', style: TextStyle(fontSize: 10, color: AppColors.muted)),
                  ]),
                ),
              ),
            ),
            _NavArrow(icon: Icons.chevron_left_rounded, onTap: () => _shiftDate(1)),
            if (!today)
              TextButton(
                onPressed: () {
                  setState(() => _date = DateTime.now());
                  _load();
                },
                child: const Text('اليوم', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // ── عدّادات الحالة ──
        Row(
          children: [
            for (final s in AttStatus.values)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: statusColors[s]!.bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(children: [
                    Text('${sheet.count(s)}',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: statusColors[s]!.main)),
                    Text(s.label, style: TextStyle(fontSize: 10.5, color: statusColors[s]!.main)),
                  ]),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (_pending > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.warning.withValues(alpha: .5)),
            ),
            child: Row(children: [
              const SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.warning),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('عمليات محفوظة محلياً في انتظار الإرسال: $_pending',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.primaryDeep)),
              ),
            ]),
          ),

        // ── بطاقة أستاذ الحلقة (حضوره مطلوب لاكتمال كرت الحلقة في الموقع) ──
        if (sheet.teacher != null) ...[
          _TeacherCard(teacher: sheet.teacher!, onStatus: (s) => _setTeacherStatus(sheet.teacher!, s)),
          const SizedBox(height: 10),
        ],

        // ── بطاقات الطلاب ──
        if (sheet.students.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.accentLight),
            ),
            child: const Column(children: [
              Icon(Icons.group_off_rounded, size: 36, color: AppColors.muted),
              SizedBox(height: 8),
              Text('لا يوجد طلاب في هذه الحلقة بعد.', style: TextStyle(color: AppColors.muted)),
            ]),
          )
        else
          for (final row in sheet.students)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StudentCard(row: row, onStatus: (s) => _setStatus(row, s)),
            ),

        if (_loading)
          const Padding(
            padding: EdgeInsets.all(10),
            child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary))),
          ),
      ];
    return [
      Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
    ];
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.primary)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _load();
    }
  }
}

String _iso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NavArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgAlt,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 22, color: AppColors.primaryDeep)),
      ),
    );
  }
}

/// بطاقة أستاذ الحلقة (بلون مغاير كما في لوحة الفرز)
class _TeacherCard extends StatelessWidget {
  final TeacherInfo teacher;
  final void Function(AttStatus) onStatus;

  const _TeacherCard({required this.teacher, required this.onStatus});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC7D8EA)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFF3E6B94),
            child: Icon(Icons.person_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('أستاذ الحلقة', style: TextStyle(fontSize: 10, color: AppColors.muted)),
              Text(teacher.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.ink)),
            ]),
          ),
          const SizedBox(width: 8),
          StatusPills(
            compact: true,
            current: teacher.status,
            onSelect: onStatus,
          ),
        ],
      ),
    );
  }
}

/// بطاقة الطالب: اسم + شريط آخر أسابيع + أزرار الحالة الأربع
class _StudentCard extends StatelessWidget {
  final StudentRow row;
  final ValueChanged<AttStatus> onStatus;

  const _StudentCard({required this.row, required this.onStatus});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentLight),
        boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(row.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.ink)),
              ),
              if (row.lastPage != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.bgAlt, borderRadius: BorderRadius.circular(8)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.menu_book_rounded, size: 12, color: AppColors.primaryDark),
                    const SizedBox(width: 4),
                    Text('ص ${row.lastPage}', textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 8),
          WeekStrip(cells: row.history, rate: row.historyRate),
          const SizedBox(height: 10),
          StatusPills(current: row.status, onSelect: onStatus),
        ],
      ),
    );
  }
}
