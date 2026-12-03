import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';

/// الصفحة 1: تسجيل الدخول برقم المعرّف (ID) الخاص بالحلقة.
class LoginScreen extends StatefulWidget {
  final Session session;

  const LoginScreen({super.key, required this.session});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _controller = TextEditingController();
  final _serverController = TextEditingController();
  bool _busy = false;
  bool _showServer = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _serverController.text = widget.session.serverUrl;
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final id = _controller.text.trim();
    setState(() {
      _error = id.isEmpty ? 'أدخل رقم المعرّف الخاص بالحلقة.' : null;
      _busy = _error == null;
    });
    if (_error != null) return;

    try {
      await widget.session.loginServer(serverUrl: _serverController.text, circleId: id);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      setState(() {
        _error = 'حدث خطأ غير متوقع، حاول مجدداً.';
        _busy = false;
      });
    }
  }

  Future<void> _demo() async {
    setState(() => _busy = true);
    await widget.session.loginDemo();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.bg),
        child: Stack(
          children: [
            // خلفية زخرفية خفيفة كما في الموقع (arch-pattern)
            const _ArchPattern(),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Logo(),
                      const SizedBox(height: 18),
                      const Text(
                        'مسجد طه',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDeep,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'تطبيق الأساتذة — الحلقات القرآنية',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.accentLight),
                          boxShadow: cardShadow(),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'تسجيل الدخول',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'أدخل رقم المعرّف (ID) الخاص بحلقتك',
                              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _controller,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 18, letterSpacing: 2, fontWeight: FontWeight.w700, color: AppColors.primaryDeep),
                              decoration: const InputDecoration(
                                hintText: 'مثال: 3',
                                prefixIcon: Icon(Icons.tag_rounded, color: AppColors.primary),
                              ),
                              onSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: 12),
                            if (_showServer) ...[
                              TextField(
                                controller: _serverController,
                                keyboardType: TextInputType.url,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 14),
                                decoration: const InputDecoration(
                                  labelText: 'عنوان الموقع (الخادم)',
                                  hintText: 'https://taha.onrender.com',
                                  prefixIcon: Icon(Icons.dns_rounded, color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_error != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.errorBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.error.withValues(alpha: .4)),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                                  ),
                                ]),
                              ),
                            ElevatedButton(
                              onPressed: _busy ? null : _login,
                              style: ElevatedButton.styleFrom(disabledBackgroundColor: AppColors.primary.withValues(alpha: .6)),
                              child: _busy
                                  ? const SizedBox(
                                      height: 22, width: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                                  : const Text('دخول'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'عنوان الخادم',
                            onPressed: () => setState(() => _showServer = !_showServer),
                            icon: const Icon(Icons.settings_outlined, color: AppColors.muted),
                          ),
                          Flexible(
                            child: TextButton(
                              onPressed: _busy ? null : _demo,
                              child: Text(
                                'تجربة التطبيق ببيانات وهمية',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: AppColors.primaryDark.withValues(alpha: .9), fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شعار المسجد داخل دائرة بتدرّج من الأبيض إلى البني (كما في brand-bar)
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 92,
        height: 92,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, AppColors.primary],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(46),
            topRight: Radius.circular(46),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(6),
          ),
          boxShadow: cardShadow(),
        ),
        child: SvgPicture.asset('assets/images/logo.svg'),
      ),
    );
  }
}

/// دوائر الخلفية الشفافة (arch-pattern بنسبة 5%)
class _ArchPattern extends StatelessWidget {
  const _ArchPattern();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, c) {
        return CustomPaint(
          size: Size(c.maxWidth, c.maxHeight),
          painter: _ArchPainter(),
        );
      }),
    );
  }
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.primary.withValues(alpha: AppColors.patternOpacity);
    canvas.drawCircle(Offset(size.width * .10, size.height * .15), 60, paint);
    canvas.drawCircle(Offset(size.width * .92, size.height * .85), 80, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
