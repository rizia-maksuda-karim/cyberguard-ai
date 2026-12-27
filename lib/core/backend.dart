import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'constants.dart';
import 'mock_data.dart';

/// Single place that talks to the FastAPI backend: login, threats, live feed.
class Backend extends ChangeNotifier {
  Backend._();
  static final Backend instance = Backend._();

  final Dio _dio = ApiClient.dio;
  String? _token;
  WebSocket? _socket;
  Timer? _retry;

  List<ThreatEvent> threats = [];
  bool connected = false;

  Future<String> login(String email, String password) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return res.data!['access_token'] as String;
  }

  Future<void> register(String username, String email, String password) =>
      _dio.post<void>(
        '/auth/register',
        data: {'username': username, 'email': email, 'password': password},
      );

  /// Sets the token, checks it, loads data and opens the live feed.
  /// Returns the profile from /auth/me.
  Future<Map<String, dynamic>> start(String token) async {
    _token = token;
    _dio.options.headers['Authorization'] = 'Bearer $token';
    final me = await _dio.get<Map<String, dynamic>>('/auth/me');
    await refresh();
    unawaited(_listen());
    return me.data!;
  }

  void stop() {
    _token = null;
    _retry?.cancel();
    _socket?.close();
    _socket = null;
    connected = false;
    threats = [];
    _dio.options.headers.remove('Authorization');
    notifyListeners();
  }

  /// Returns a message to show the user.
  Future<String> blockIp(String ip, String reason) async {
    try {
      await _dio.post<void>('/blocked-ips/', data: {'ip': ip, 'reason': reason});
      return '$ip is now blocked';
    } catch (e) {
      return backendError(e);
    }
  }

  Future<List<String>> blockedIps() async {
    final res = await _dio.get<List<dynamic>>('/blocked-ips/');
    return [for (final e in res.data!) (e as Map)['ip'] as String];
  }

  Future<void> unblockIp(String ip) => _dio.delete<void>('/blocked-ips/$ip');

  Future<void> refresh() async {
    try {
      final res = await _dio.get<List<dynamic>>('/threats/');
      threats = res.data!
          .map((e) => _toEvent(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.time.compareTo(a.time));
      notifyListeners();
    } on DioException catch (e) {
      debugPrint('Could not load threats: ${e.message}');
    }
  }

  Future<void> _listen() async {
    final token = _token;
    if (token == null) return;
    _retry?.cancel();
    await _socket?.close();
    try {
      final url = '${baseUrl.replaceFirst('http', 'ws')}/ws?token=$token';
      final socket = await WebSocket.connect(url);
      _socket = socket;
      connected = true;
      notifyListeners();
      socket.listen(
        (data) {
          final message = jsonDecode(data as String) as Map<String, dynamic>;
          if (message['type'] == 'new_threat') refresh();
        },
        onDone: () => _reconnect(socket),
        onError: (_) => _reconnect(socket),
      );
    } catch (_) {
      _reconnect(null);
    }
  }

  void _reconnect(WebSocket? socket) {
    if (_token == null || socket != _socket) return;
    connected = false;
    notifyListeners();
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 5), () {
      refresh();
      _listen();
    });
  }

  ThreatEvent _toEvent(Map<String, dynamic> json) {
    final severity = switch ((json['severity'] as String).toLowerCase()) {
      'critical' || 'high' => AlertSeverity.critical,
      'warning' || 'medium' => AlertSeverity.warning,
      _ => AlertSeverity.info,
    };
    final description = json['description'] as String? ?? 'No description';
    // The AI endpoint writes "risk N/100"; manual entries have no score.
    final match = RegExp(r'risk (\d+)/100').firstMatch(description);
    final risk = match != null
        ? int.parse(match.group(1)!)
        : switch (severity) {
            AlertSeverity.critical => 90,
            AlertSeverity.warning => 60,
            AlertSeverity.info => 20,
          };
    final rawTime = json['detected_at'] as String;
    final hasTz = RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(rawTime);
    final parsedTime = DateTime.parse(hasTz ? rawTime : '${rawTime}Z').toLocal();
    return ThreatEvent(
      id: json['id'] as int,
      title: json['threat_type'] as String,
      type: json['threat_type'] as String,
      ip: json['source_ip'] as String? ?? 'Unknown',
      country: 'Unknown',
      severity: severity,
      time: parsedTime,
      risk: risk,
      reasons: description.split('\n'),
    );
  }
}

/// Readable message for a failed request.
String backendError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['detail'] is String) return data['detail'] as String;
    if (error.response?.statusCode == 422) return 'Check the email address';
    return 'Cannot reach the server at $baseUrl';
  }
  return error.toString();
}
