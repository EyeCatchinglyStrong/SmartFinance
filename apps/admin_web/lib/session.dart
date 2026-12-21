import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:smartfinance_admin_api/api.dart';
export 'package:smartfinance_admin_api/api.dart';

typedef Json = Map<String, dynamic>;
final sessionProvider = Provider((ref) {
  final session = Session(http.Client());
  ref.onDispose(session.dispose);
  return session;
});

class Failure implements Exception {
  final int status;
  const Failure(this.status);
  String get message => switch (status) {
    401 => 'ایمیل، رمز عبور یا کد ورود نامعتبر است.',
    403 => 'دسترسی کافی ندارید.',
    423 => 'حساب برای ۱۵ دقیقه قفل شده است.',
    429 => 'تعداد درخواست‌ها بیش از حد مجاز است.',
    409 => 'نسخه تغییر کرده است. دوباره بارگیری کنید.',
    422 => 'اطلاعات واردشده را بررسی کنید.',
    _ => 'ارتباط با سرویس برقرار نشد. دوباره تلاش کنید.',
  };
}

class Session extends ChangeNotifier {
  Session(this._client);
  final http.Client _client;
  String? _access;
  bool mustChange = false;
  bool get active => _access != null;
  Future<void>? _refreshing;
  int _epoch = 0;

  Future<Json> _send(
    Operation op, {
    String? id,
    Json? body,
    String? window,
  }) async {
    const prefix = String.fromEnvironment(
      'ADMIN_API_PREFIX',
      defaultValue: '/api',
    );
    final uri = Uri.base
        .resolve('$prefix${op.route(id)}')
        .replace(queryParameters: window == null ? null : {'window': window});
    final request = http.Request(op.method, uri);
    if (_access != null && op != Operation.adminRefresh)
      request.headers['Authorization'] = 'Bearer $_access';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 20)),
      );
      if (response.statusCode < 200 || response.statusCode >= 300)
        throw Failure(response.statusCode);
      return response.bodyBytes.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure(0);
    }
  }

  void _update(Json data) {
    final token = data['access_token'];
    if (token is! String ||
        token.isEmpty ||
        data['must_change_password'] is! bool)
      throw const Failure(0);
    _access = token;
    mustChange = data['must_change_password'];
    notifyListeners();
  }

  void _clear() {
    _epoch++;
    _access = null;
    mustChange = false;
    notifyListeners();
  }

  Future<void> login(Json credentials) async {
    _update(await _send(Operation.adminLogin, body: credentials));
  }

  Future<void> logout() async {
    try {
      await _send(Operation.adminLogout);
    } on Failure {
      /* Always discard local access. */
    } finally {
      _clear();
    }
  }

  Future<void> _refresh() async {
    final epoch = _epoch;
    try {
      final data = await _send(Operation.adminRefresh);
      if (epoch == _epoch) _update(data);
    } on Failure {
      if (epoch == _epoch) _clear();
      rethrow;
    } finally {
      _refreshing = null;
    }
  }

  Future<Json> call(
    Operation op, {
    String? id,
    Json? body,
    String? window,
  }) async {
    if (!active) throw const Failure(401);
    final token = _access;
    final epoch = _epoch;
    Future<Json> run() => _send(op, id: id, body: body, window: window);
    try {
      return await run();
    } on Failure catch (e) {
      if (e.status != 401 ||
          epoch != _epoch ||
          op == Operation.adminChangePassword)
        rethrow;
      if (token == _access) await (_refreshing ??= _refresh());
      if (!active || mustChange || epoch != _epoch) rethrow;
      return run();
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
