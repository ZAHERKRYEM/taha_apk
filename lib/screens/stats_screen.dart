import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/status_pills.dart';

/// الصفحة 3: إحصائيات الحلقة — فترة زمنية + ملخص + اتجاه أسبوعي/شهري + جدول الطلاب.
class StatsScreen extends StatefulWidget {
  final Session session;

  const StatsScreen({super.key, required this.session});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime? _from, _to;
  CircleStats? _stats;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // الافتراضي: آخر 30 يوماً
    final now = DateTime.now();
    _from = now.subtract(const Duration(days: 29));
    _to = now;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await widget.session.api.stats(_iso(_from!), _iso(_to!));
      if (mounted) setState(() => _stats = s);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'حدث خطأ غير متوقع.';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _quick(int days) {
    final now = DateTime.now();
    setState(() {
      _from = days == 0 ? null : now.subtract(Duration(days: days - 1));
      _to = now;
    });
    _load();
  }

  Future<void> _pick(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => isFrom ? _from = picked : _to = picked);
      _load();
    }
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    if (s == null) {
      if (_error != null) {
        return ListView(children: [
          const SizedBox(height: 80),
          const Icon(Icons.error_outline, size: 44, color: AppColors.muted),
          Center(
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_error!, style: const TextStyle(color: AppColors.muted)))),
          TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
        ]);
      }
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 3, color: AppColors.primary, backgroundColor: AppColors.bgAlt),
          ),

        // ── الفترة ──
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.accentLight)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Icon(Icons.date_range_rounded, size: 18, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('من ${_fmt(s.from)} إلى ${_fmt(s.to)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.ink)),
                ),
              ]),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _QuickChip(label: 'أسبوع', onTap: () => _quick(7)),
                  _QuickChip(label: '30 يوماً', onTap: () => _quick(30)),
                  _QuickChip(label: '90 يوماً', onTap: () => _quick(90)),
                  _QuickChip(label: 'كل الفترة', onTap: () => _quick(0)),
                  _QuickChip(label: 'من …', onTap: () => _pick(true)),
                  _QuickChip(label: 'إلى …', onTap: () => _pick(false)),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── ملخص الفترة ──
        Row(
          children: [
            _RateCard(rate: s.rate),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Row(children: [
                    _MiniStat(label: 'أيام الدوام', value: '${s.sessions}', color: AppColors.primaryDeep, bg: AppColors.bgAlt),
                    const SizedBox(width: 8),
                    _MiniStat(label: 'الطلاب', value: '${s.students.length}', color: AppColors.primaryDark, bg: AppColors.bgAlt),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    _MiniStat(label: 'غير مسجَّل', value: '${s.unrecorded}', color: AppColors.muted, bg: AppColors.bgAlt),
                    const SizedBox(width: 8),
                    _MiniStat(label: 'التسميعات', value: '${s.students.fold<int>(0, (a, b) => a + b.recitations)}', color: AppColors.primaryDeep, bg: AppColors.bgAlt),
                  ]),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ── عدّادات الحالة ──
        Row(
          children: [
            _StatusCount(status: AttStatus.present, n: s.present),
            _StatusCount(status: AttStatus.late, n: s.late),
            _StatusCount(status: AttStatus.excused, n: s.excused),
            _StatusCount(status: AttStatus.absent, n: s.absent),
          ],
        ),
        const SizedBox(height: 12),

        // ── الاتجاه الأسبوعي ──
        if (s.weekly.length >= 2) ...[
          _ChartCard(
            title: 'نسبة الحضور أسبوعياً',
            child: SizedBox(height: 120, child: _Bars(points: s.weekly, keyKind: 'week')),
          ),
          const SizedBox(height: 12),
        ],
        if (s.monthly.length >= 2) ...[
          _ChartCard(
            title: 'نسبة الحضور شهرياً',
            child: SizedBox(height: 120, child: _Bars(points: s.monthly, keyKind: 'month')),
          ),
          const SizedBox(height: 12),
        ],

        // ── جدول الطلاب ──
        _ChartCard(
          title: 'الطلاب خلال الفترة (مرتبون بالحضور)',
          child: Column(
            children: [
              for (final st in s.students)
                _StudentStatsRow(st: st),
              if (s.students.isEmpty)
                const Padding(padding: EdgeInsets.all(14), child: Text('لا بيانات في هذه الفترة.', style: TextStyle(color: AppColors.muted))),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }
}

String _iso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.bgAlt,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.accentLight),
          ),
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDeep)),
        ),
      ),
    );
  }
}

class _RateCard extends StatelessWidget {
  final int? rate;

  const _RateCard({required this.rate});

  @override
  Widget build(BuildContext context) {
    final color = rate == null
        ? AppColors.muted
        : rate! >= 80
            ? AppColors.success
            : rate! >= 60
                ? AppColors.warning
                : AppColors.error;
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.accentLight)),
      child: Column(
        children: [
          const Text('نسبة الحضور', style: TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(rate == null ? '—' : '$rate٪',
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final Color color, bg;

  const _MiniStat({required this.label, required this.value, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

class _StatusCount extends StatelessWidget {
  final AttStatus status;
  final int n;

  const _StatusCount({required this.status, required this.n});

  @override
  Widget build(BuildContext context) {
    final c = statusColors[status]!;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10)),
        child: Column(children: [
          Text('$n', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.main)),
          Text(status.label, style: TextStyle(fontSize: 10.5, color: c.main)),
        ]),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.accentLight)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.ink)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// مخطط أعمدة بسيط مرسوم يدوياً (كما يرسم الموقع مخططاته SVG بلا مكتبات)
class _Bars extends StatelessWidget {
  final List<TrendPoint> points;
  final String keyKind; // 'week' | 'month'

  const _Bars({required this.points, required this.keyKind});

  String _label(String key) {
    if (keyKind == 'month') {
      const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
      final p = key.split('-');
      return months[int.parse(p[1]) - 1];
    }
    return key.substring(8); // اليوم فقط من تاريخ بداية الأسبوع
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in points)
          Expanded(
            child: Column(
              children: [
                Text(p.rate == null ? '—' : '${p.rate}',
                    style: const TextStyle(fontSize: 9, color: AppColors.primaryDeep, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: (p.rate ?? 0) / 100,
                      child: Container(
                        width: 18,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(_label(p.key), style: const TextStyle(fontSize: 9, color: AppColors.muted)),
              ],
            ),
          ),
      ],
    );
  }
}

/// صف طالب في جدول الإحصائيات: الاسم + شريط النسبة الملون + العدّادات
class _StudentStatsRow extends StatelessWidget {
  final StudentStats st;

  const _StudentStatsRow({required this.st});

  @override
  Widget build(BuildContext context) {
    final rate = st.rate;
    final color = rate == null
        ? AppColors.muted
        : rate >= 80
            ? AppColors.success
            : rate >= 60
                ? AppColors.warning
                : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.bgAlt))),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(st.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.ink)),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (rate ?? 0) / 100,
                  minHeight: 6,
                  backgroundColor: AppColors.bgAlt,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          _Cell(label: 'حاضر', v: st.present, color: AppColors.success),
          _Cell(label: 'متأخر', v: st.late, color: AppColors.late),
          _Cell(label: 'غائب', v: st.absent, color: AppColors.error),
          _Cell(label: 'إذن', v: st.excused, color: AppColors.warning),
          SizedBox(
            width: 44,
            child: Text(
              rate == null ? '—' : '$rate٪',
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String label;
  final int v;
  final Color color;

  const _Cell({required this.label, required this.v, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      child: Column(
        children: [
          Text('$v', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color)),
          Text(label, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
        ],
      ),
    );
  }
}
