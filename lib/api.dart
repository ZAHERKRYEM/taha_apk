import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// استثناء مخصص — رسالة جاهزة للعرض بالعربية
class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

/// واجهة الاتصال: خادم حقيقي (Django: halaqat/teacher_api.py) أو بيانات تجريبية
abstract class HalaqatApi {
  Future<CircleInfo> login(String circleId);
  Future<StudentsSheet> students(String date);
  Future<void> saveAttendance(String date, List<({int studentId, AttStatus status})> records);
  Future<void> saveTeacherAttendance(String date, AttStatus status);
  Future<CircleStats> stats(String from, String to);
  void dispose() {}
}

/// ═══════════════ الوضع الحقيقي: خادم Django ═══════════════
class RestApi implements HalaqatApi {
  final http.Client _http = http.Client();
  String baseUrl; // مثل https://taha-x.onrender.com
  String? token;

  RestApi({required this.baseUrl, this.token});

  Uri _uri(String path, [Map<String, String>? query]) {
    var b = baseUrl.trim();
    if (b.isEmpty) {
      throw ApiException('لم يُضبَط عنوان الخادم — أضفه من أيقونة الإعدادات.');
    }
    if (!b.startsWith('http')) b = 'https://$b';
    return Uri.parse('$b/api/teacher-app/$path').replace(queryParameters: query);
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() fn) async {
    http.Response r;
    try {
      r = await fn().timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw ApiException('الاتصال بالخادم يستغرق وقتاً طويلاً، حاول مجدداً.');
    } catch (_) {
      throw ApiException('تعذّر الوصول للخادم — تحقق من العنوان والإنترنت.');
    }
    if (r.statusCode >= 500) throw ApiException('خطأ في الخادم، حاول لاحقاً.');
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('استجابة غير مفهومة من الخادم.');
    }
    if (r.statusCode == 401) throw ApiException(body['error'] as String? ?? 'انتهت الجلسة، أعد الدخول.');
    if (body['ok'] != true) throw ApiException(body['error'] as String? ?? 'حدث خطأ غير متوقع.');
    return body;
  }

  @override
  Future<CircleInfo> login(String circleId) async {
    final body = await _send(() => _http.post(
          _uri('login/'),
          headers: _headers,
          body: jsonEncode({'circle_id': circleId.trim()}),
        ));
    token = body['token'] as String?;
    return CircleInfo.fromJson(body['circle'] as Map<String, dynamic>);
  }

  @override
  Future<StudentsSheet> students(String date) async {
    final body = await _send(() => _http.get(_uri('circle/students/', {'date': date}), headers: _headers));
    return StudentsSheet.fromJson(body);
  }

  @override
  Future<void> saveAttendance(String date, List<({int studentId, AttStatus status})> records) async {
    await _send(() => _http.post(
          _uri('circle/attendance/'),
          headers: _headers,
          body: jsonEncode({
            'date': date,
            'records': [for (final r in records) {'student_id': r.studentId, 'status': r.status.value}],
          }),
        ));
  }

  @override
  Future<void> saveTeacherAttendance(String date, AttStatus status) async {
    await _send(() => _http.post(
          _uri('circle/attendance/'),
          headers: _headers,
          body: jsonEncode({'date': date, 'kind': 'teacher', 'status': status.value}),
        ));
  }

  @override
  Future<CircleStats> stats(String from, String to) async {
    final body =
        await _send(() => _http.get(_uri('circle/stats/', {'from': from, 'to': to}), headers: _headers));
    return CircleStats.fromJson(body);
  }

  @override
  void dispose() => _http.close();
}

/// ═══════════════ الوضع التجريبي: بيانات محلية بلا خادم ═══════════════
/// لمعاينة التطبيق قبل ربطه بالموقع — نفس شكل الاستجابات تماماً.
class DemoApi implements HalaqatApi {
  static const _names = [
    'خالد الحسن', 'عمر الشمري', 'يوسف الأمين', 'محمود درويش', 'أنس المبارك',
    'سيف الدين راتب', 'إياس النجار', 'حمزة الخوري', 'زياد صالح', 'طه العابد',
    'كرم الشهير', 'أسيد الحمصي',
  ];
  static const _circleName = 'حلقة المفاتيح (تجريبي)';
  final Map<int, Map<String, AttStatus>> _records = {}; // studentId → date → status
  final Map<String, AttStatus> _teacher = {};

  CircleInfo get _circle => CircleInfo(id: 7, name: _circleName, teacherName: 'أ. أحمد الخطيب', studentCount: _names.length);

  @override
  Future<CircleInfo> login(String circleId) async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (int.tryParse(circleId.trim()) == null) {
      throw ApiException('أدخل رقماً صحيحاً لمعرّف الحلقة.');
    }
    return _circle;
  }

  StudentsSheet _sheet(String date) {
    final rnd = math.Random(date.hashCode);
    return StudentsSheet(
      date: date,
      circle: _circle,
      teacher: const TeacherInfo(id: 1, name: 'أ. أحمد الخطيب', status: null),
      students: [
        for (var i = 0; i < _names.length; i++)
          StudentRow(
            id: i + 1,
            name: _names[i],
            status: _records[i + 1]?[date],
            historyRate: 55 + rnd.nextInt(46),
            lastPage: i == 0 ? 214 : 30 + rnd.nextInt(500),
            history: [
              for (var d = 12; d >= 1; d--)
                HistoryCell(
                  date: DateTime.now().subtract(Duration(days: d)),
                  status: switch (rnd.nextInt(10)) {
                    0 => AttStatus.absent,
                    1 => AttStatus.late,
                    2 => null,
                    _ => AttStatus.present,
                  },
                ),
            ],
          ),
      ],
    );
  }

  @override
  Future<StudentsSheet> students(String date) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _sheet(date);
  }

  @override
  Future<void> saveAttendance(String date, List<({int studentId, AttStatus status})> records) async {
    await Future.delayed(const Duration(milliseconds: 350));
    for (final r in records) {
      (_records[r.studentId] ??= {})[date] = r.status;
    }
  }

  @override
  Future<void> saveTeacherAttendance(String date, AttStatus status) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _teacher[date] = status;
  }

  @override
  void dispose() {}

  @override
  Future<CircleStats> stats(String from, String to) async {
    await Future.delayed(const Duration(milliseconds: 700));
    final rnd = math.Random(from.hashCode + to.hashCode);
    final students = [
      for (var i = 0; i < _names.length; i++)
        StudentStats(
          id: i + 1,
          name: _names[i],
          present: 18 - (i % 5) * 2, late: i % 3, absent: (i * 2) % 6, excused: i % 2,
          sessions: 24,
          rate: 60 + ((i * 37) % 41),
          recitations: 2 + (i % 7), ayahs: 30 + (i * 13) % 220,
          lastPage: i == 0 ? 214 : 60 + (i * 29) % 540,
        ),
    ]..sort((a, b) => (b.rate ?? 0).compareTo(a.rate ?? 0));
    return CircleStats(
      from: DateTime.parse(from),
      to: DateTime.parse(to),
      circle: _circle,
      present: 812, late: 57, absent: 96, excused: 41,
      sessions: 24, unrecorded: 18, rate: 84,
      students: students,
      weekly: [
        for (var w = 7; w >= 0; w--)
          TrendPoint(
            key: DateTime.now().subtract(Duration(days: w * 7)).toIso8601String().substring(0, 10),
            rate: 70 + rnd.nextInt(30),
          ),
      ],
      monthly: [
        for (var m = 3; m >= 0; m--)
          TrendPoint(
            key: DateTime(DateTime.now().year, DateTime.now().month - m).toIso8601String().substring(0, 7),
            rate: 72 + rnd.nextInt(27),
          ),
      ],
    );
  }
}

/// ═══════════════ طبقة العمل دون اتصال (مثل offline.js في الموقع) ═══════════════
/// عند فشل الإرسال تُخزَّن العملية في طابور محلي وتُعاد تلقائياً عند رجوع الاتصال.
class OfflineQueue {
  static const _key = 'taha_pending_ops';
  Future<SharedPreferences>? _prefs;

  Future<SharedPreferences> get _p => _prefs ??= SharedPreferences.getInstance();

  Future<int> count() async {
    final p = await _p;
    return (jsonDecode(p.getString(_key) ?? '[]') as List).length;
  }

  Future<void> push(Map<String, dynamic> op) async {
    final p = await _p;
    final list = (jsonDecode(p.getString(_key) ?? '[]') as List).cast<Map<String, dynamic>>();
    list.add(op);
    await p.setString(_key, jsonEncode(list));
  }

  Future<void> flush(HalaqatApi api, {void Function(int left)? onProgress}) async {
    final p = await _p;
    final list = (jsonDecode(p.getString(_key) ?? '[]') as List).cast<Map<String, dynamic>>();
    while (list.isNotEmpty) {
      final op = list.first;
      try {
        if (op['kind'] == 'teacher') {
          await api.saveTeacherAttendance(op['date'] as String, statusFromValue(op['status'] as String)!);
        } else {
          await api.saveAttendance(op['date'] as String, [
            (studentId: op['student_id'] as int, status: statusFromValue(op['status'] as String)!),
          ]);
        }
        list.removeAt(0);
        onProgress?.call(list.length);
      } on ApiException {
        break; // الخادم لا يزال غير متاح — نحاول لاحقاً
      }
    }
    await p.setString(_key, jsonEncode(list));
  }
}
