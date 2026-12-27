import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

// ═════════════════════════════════════════════
// ALL DUMMY DATA LIVES IN THIS FILE.
// Replace these with real API calls later.
// ═════════════════════════════════════════════

enum AlertSeverity { critical, warning, info }

extension AlertSeverityX on AlertSeverity {
  Color get color {
    switch (this) {
      case AlertSeverity.critical:
        return AppColors.red;
      case AlertSeverity.warning:
        return AppColors.orange;
      case AlertSeverity.info:
        return AppColors.info;
    }
  }

  IconData get icon {
    switch (this) {
      case AlertSeverity.critical:
        return Icons.warning_rounded;
      case AlertSeverity.warning:
        return Icons.error_rounded;
      case AlertSeverity.info:
        return Icons.info_rounded;
    }
  }

  String get label {
    switch (this) {
      case AlertSeverity.critical:
        return 'CRITICAL';
      case AlertSeverity.warning:
        return 'WARNING';
      case AlertSeverity.info:
        return 'INFO';
    }
  }
}

/// One entry in the Live Monitor feed.
class ThreatEvent {
  final int id;
  final String title;
  final String type; // Brute Force, Bot, Phishing, DoS, Normal
  final String ip;
  final String country;
  final AlertSeverity severity;
  final DateTime time;
  final int risk; // 0-100
  final List<String> reasons;

  const ThreatEvent({
    this.id = 0,
    required this.title,
    required this.type,
    required this.ip,
    required this.country,
    required this.severity,
    required this.time,
    required this.risk,
    required this.reasons,
  });
}

/// One card on the Alerts screen.
class AlertItem {
  final String title;
  final String message;
  final String ip;
  final String ago;
  final AlertSeverity severity;
  final Color color;
  final int risk;
  final String country;
  final List<String> reasons;
  bool read;

  AlertItem({
    required this.title,
    required this.message,
    required this.ip,
    required this.ago,
    required this.severity,
    required this.color,
    required this.risk,
    required this.country,
    required this.reasons,
    this.read = false,
  });

  IconData get icon => severity.icon;
}

class CountryStat {
  final String name;
  final String flag; // emoji, empty = globe icon
  final double percent;
  final Color color;

  const CountryStat(this.name, this.flag, this.percent, this.color);
}

class LogLine {
  final DateTime time;
  final String ip;
  final String path;
  final int status;

  const LogLine({
    required this.time,
    required this.ip,
    required this.path,
    required this.status,
  });
}

class _EventTemplate {
  final String title;
  final String type;
  final AlertSeverity severity;
  final int minRisk;
  final int maxRisk;
  final List<String> reasons;

  const _EventTemplate(
    this.title,
    this.type,
    this.severity,
    this.minRisk,
    this.maxRisk,
    this.reasons,
  );
}

class MockData {
  MockData._();

  // ───────── Dashboard ─────────
  static const String securityScore = '98';
  static const String threatsToday = '3';
  static const String requests = '24K';

  /// Network activity in thousands (0-20).
  static const List<double> initialNetwork = [
    3, 5, 4, 8, 6, 11, 9, 14, 12, 17, 15, 20
  ];

  static double nextNetworkPoint(Random r, double last) {
    final next = last + (r.nextDouble() * 10 - 5);
    return next.clamp(2.0, 20.0).toDouble();
  }

  // ───────── Live Monitor ─────────
  static const List<String> attackTypes = [
    'Brute Force',
    'Bot',
    'Phishing',
    'DoS',
  ];
  static const List<int> baseAttackCounts = [34, 52, 21, 12];

  static List<ThreatEvent> initialEvents() {
    final now = DateTime.now();
    return [
      ThreatEvent(
        title: 'Suspicious Bot Attack',
        type: 'Bot',
        ip: '192.168.1.105',
        country: 'United States',
        severity: AlertSeverity.critical,
        time: now.subtract(const Duration(seconds: 2)),
        risk: 88,
        reasons: const [
          'Request rate is 12x above normal',
          'Unusual user-agent string',
        ],
      ),
      ThreatEvent(
        title: 'Brute Force Attempt',
        type: 'Brute Force',
        ip: '203.0.113.42',
        country: 'Russia',
        severity: AlertSeverity.warning,
        time: now.subtract(const Duration(seconds: 5)),
        risk: 72,
        reasons: const [
          '47 failed logins within 60 seconds',
          'IP appears in a known attacker list',
        ],
      ),
      ThreatEvent(
        title: 'Normal Traffic',
        type: 'Normal',
        ip: '172.16.0.12',
        country: 'Local network',
        severity: AlertSeverity.info,
        time: now.subtract(const Duration(seconds: 8)),
        risk: 8,
        reasons: const [
          'Matches the normal traffic baseline',
          'Known trusted IP range',
        ],
      ),
      ThreatEvent(
        title: 'Phishing Attempt',
        type: 'Phishing',
        ip: '198.51.100.23',
        country: 'China',
        severity: AlertSeverity.critical,
        time: now.subtract(const Duration(seconds: 10)),
        risk: 81,
        reasons: const [
          'Link domain imitates a trusted brand',
          'Sender is not in the contact history',
        ],
      ),
    ];
  }

  static const List<_EventTemplate> _templates = [
    _EventTemplate('Suspicious Bot Attack', 'Bot', AlertSeverity.critical, 70,
        95, ['Request rate is 12x above normal', 'Unusual user-agent string']),
    _EventTemplate('Brute Force Attempt', 'Brute Force', AlertSeverity.warning,
        50, 85, [
      'Many failed logins in a short time',
      'IP appears in a known attacker list',
    ]),
    _EventTemplate('Normal Traffic', 'Normal', AlertSeverity.info, 3, 25, [
      'Matches the normal traffic baseline',
      'Known trusted IP range',
    ]),
    _EventTemplate('Phishing Attempt', 'Phishing', AlertSeverity.critical, 60,
        92, [
      'Link domain imitates a trusted brand',
      'Sender is not in the contact history',
    ]),
    _EventTemplate('DoS Flood Detected', 'DoS', AlertSeverity.critical, 80, 99, [
      'Traffic spike of 40x in 10 seconds',
      'Requests come from many unrelated IPs',
    ]),
  ];

  static const List<String> _countryPool = [
    'United States',
    'China',
    'Russia',
    'Brazil',
    'India',
    'Germany',
  ];

  static String randomIp(Random r) =>
      '${r.nextInt(223) + 1}.${r.nextInt(256)}.${r.nextInt(256)}.${r.nextInt(254) + 1}';

  static ThreatEvent randomEvent(Random r) {
    final t = _templates[r.nextInt(_templates.length)];
    final risk = t.minRisk + r.nextInt(t.maxRisk - t.minRisk + 1);
    return ThreatEvent(
      title: t.title,
      type: t.type,
      ip: randomIp(r),
      country: _countryPool[r.nextInt(_countryPool.length)],
      severity: t.severity,
      time: DateTime.now(),
      risk: risk,
      reasons: t.reasons,
    );
  }

  static List<LogLine> logs() {
    final r = Random(7);
    final now = DateTime.now();
    const paths = [
      '/login',
      '/admin',
      '/api/v1/users',
      '/wp-login.php',
      '/search',
      '/checkout',
    ];
    const codes = [200, 200, 302, 401, 403, 404, 500];
    return List<LogLine>.generate(
      40,
      (i) => LogLine(
        time: now.subtract(Duration(seconds: i * 7 + 3)),
        ip: randomIp(r),
        path: paths[r.nextInt(paths.length)],
        status: codes[r.nextInt(codes.length)],
      ),
    );
  }

  // ───────── Attack Map ─────────
  static const List<CountryStat> countries = [
    CountryStat('USA', '🇺🇸', 35.2, AppColors.red),
    CountryStat('China', '🇨🇳', 28.7, AppColors.orange),
    CountryStat('Russia', '🇷🇺', 17.1, AppColors.green),
    CountryStat('Others', '', 18.0, AppColors.lightBlue),
  ];

  /// Attack origins as (longitude, latitude).
  static const List<Offset> attackSources = [
    Offset(-100, 40), // USA
    Offset(105, 35), // China
    Offset(60, 58), // Russia
    Offset(10, 50), // Germany / Europe
    Offset(78, 22), // India
    Offset(-50, -10), // Brazil
    Offset(135, -25), // Australia
    Offset(20, 5), // Africa
  ];

  /// The protected "server" the arcs point to.
  static const Offset serverLocation = Offset(-100, 40);

  // ───────── Alerts ─────────
  static List<AlertItem> initialAlerts() => [
        AlertItem(
          title: 'Critical Alert',
          message: 'Brute Force Attack',
          ip: '203.0.113.42',
          ago: '2m ago',
          severity: AlertSeverity.critical,
          color: AppColors.red,
          risk: 92,
          country: 'Russia',
          reasons: const [
            '47 failed logins within 60 seconds',
            'IP appears in a known attacker list',
          ],
        ),
        AlertItem(
          title: 'Warning',
          message: 'Suspicious Bot',
          ip: '192.168.1.105',
          ago: '5m ago',
          severity: AlertSeverity.warning,
          color: AppColors.orange,
          risk: 68,
          country: 'United States',
          reasons: const [
            'Request rate is 12x above normal',
            'Unusual user-agent string',
          ],
        ),
        AlertItem(
          title: 'Info',
          message: 'New Login',
          ip: '172.16.0.12',
          ago: '8m ago',
          severity: AlertSeverity.info,
          color: AppColors.info,
          risk: 18,
          country: 'Local network',
          reasons: const [
            'Login from a new device',
            'Time of login matches normal activity',
          ],
          read: true,
        ),
        AlertItem(
          title: 'Info',
          message: 'Phishing Attempt',
          ip: '198.51.100.23',
          ago: '10m ago',
          severity: AlertSeverity.info,
          color: AppColors.purple,
          risk: 74,
          country: 'China',
          reasons: const [
            'Link domain imitates a trusted brand',
            'Sender is not in the contact history',
          ],
          read: true,
        ),
      ];
}
