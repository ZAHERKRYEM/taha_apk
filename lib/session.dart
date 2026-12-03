import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

/// حالة جلسة التطبيق: الخادم، التوكن، بيانات الحلقة — تُحفظ محلياً فتبقى بعد إغلاق التطبيق.
class Session extends ChangeNotifier {
  static const _kServer = 'taha_server_url';
  static const _kToken = 'taha_token';
  static const _kCircle = 'taha_circle';
  static const _kDemo = 'taha_demo';

  HalaqatApi? _api;
  CircleInfo? circle;
  bool demo = false;
  String serverUrl = '';

  HalaqatApi get api => _api!;
  bool get isLoggedIn => _api != null && circle != null;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    serverUrl = p.getString(_kServer) ?? '';
    final token = p.getString(_kToken);
    final cj = p.getString(_kCircle);
    demo = p.getBool(_kDemo) ?? false;
    if (demo) {
      _api = DemoApi();
      circle = const CircleInfo(id: 7, name: 'حلقة المفاتيح (تجريبي)', teacherName: 'أ. أحمد الخطيب', studentCount: 12);
    } else if (token != null && cj != null) {
      _api = RestApi(baseUrl: serverUrl, token: token);
      try {
        circle = CircleInfo.fromJson(jsonDecode(cj) as Map<String, dynamic>);
      } catch (_) {
        circle = null;
      }
    }
  }

  Future<void> loginServer({required String serverUrl, required String circleId}) async {
    final api = RestApi(baseUrl: serverUrl);
    final c = await api.login(circleId);
    _api = api;
    circle = c;
    demo = false;
    this.serverUrl = serverUrl.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kServer, this.serverUrl);
    await p.setString(_kToken, api.token ?? '');
    await p.setString(_kCircle, jsonEncode({'id': c.id, 'name': c.name, 'teacher_name': c.teacherName, 'student_count': c.studentCount}));
    await p.setBool(_kDemo, false);
    notifyListeners();
  }

  /// وضع التجربة بلا خادم (بيانات عرض محلية)
  Future<void> loginDemo() async {
    _api = DemoApi();
    demo = true;
    circle = const CircleInfo(id: 7, name: 'حلقة المفاتيح (تجريبي)', teacherName: 'أ. أحمد الخطيب', studentCount: 12);
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kDemo, true);
    notifyListeners();
  }

  Future<void> logout() async {
    _api?.dispose();
    _api = null;
    circle = null;
    demo = false;
    final p = await SharedPreferences.getInstance();
    await p.remove(_kToken);
    await p.remove(_kCircle);
    await p.setBool(_kDemo, false);
    notifyListeners();
  }
}
