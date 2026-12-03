import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../session.dart';
import '../theme.dart';
import 'attendance_screen.dart';
import 'stats_screen.dart';

/// الهيكل الرئيسي بعد الدخول: شريط سفلي بنمط الموقع (bottom-nav) بتبويبين:
/// الحضور و الإحصائيات.
class HomeShell extends StatefulWidget {
  final Session session;

  const HomeShell({super.key, required this.session});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final circle = widget.session.circle!;
    return Scaffold(
      // الشريط العلوي: نفس تدرّج brand-bar في الموقع — عنصر أول في الجسم
      // (وليس appBar: الشريط المخصص كان يتغلب على لمسات الجسم في نسخة الويب)
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.white, AppColors.bgAlt],
              ),
              border: Border(bottom: BorderSide(color: AppColors.accentLight)),
            ),
            child: SafeArea(
              bottom: false,
              top: false,
              child: SizedBox(
                height: 64,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const _LogoBadge(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              circle.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.primaryDeep),
                            ),
                            Text(
                              circle.teacherName.isEmpty ? 'حلقة قرآنية' : 'الأستاذ ${circle.teacherName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      _IconBtn(
                        icon: Icons.logout_rounded,
                        tooltip: 'تسجيل الخروج',
                        onTap: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              title: const Text('تسجيل الخروج', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                              content: const Text('هل تريد الخروج من حلقتك؟', style: TextStyle(fontSize: 14)),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('خروج', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) await widget.session.logout();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? AttendanceScreen(session: widget.session)
                : StatsScreen(session: widget.session),
          ),
        ],
      ),
      // الشريط السفلي بنفس ألوان الموقع
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.accentLight)),
          boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: .8), blurRadius: 20, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.fact_check_rounded,
                  label: 'الحضور',
                  active: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                _NavItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'الإحصائيات',
                  active: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, AppColors.primary]),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20), topRight: Radius.circular(20),
          bottomLeft: Radius.circular(4), bottomRight: Radius.circular(4),
        ),
        boxShadow: cardShadow(),
      ),
      child: SvgPicture.asset('assets/images/logo.svg'),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _IconBtn({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.bgAlt,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 20, color: AppColors.primaryDeep),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primaryDark : AppColors.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}
