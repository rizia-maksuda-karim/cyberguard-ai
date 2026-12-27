import 'package:flutter/material.dart';

import '../../core/backend.dart';
import '../../core/theme.dart';
import '../alerts/alerts_page.dart';

class DashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigateToTab;
  final AlertsController alerts;

  const DashboardPage({
    super.key,
    required this.onNavigateToTab,
    required this.alerts,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: _buildDrawer(context),
        body: SafeArea(
          child: Column(
            children: [
              ListenableBuilder(
                listenable: alerts,
                builder: (ctx, _) => _TopBar(
                  notificationCount: alerts.unreadCount,
                  onMenuTap: () => Scaffold.of(ctx).openDrawer(),
                  onNotificationTap: () => onNavigateToTab(3),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    children: [
                      ListenableBuilder(
                        listenable: Backend.instance,
                        builder: (context, _) => _Summary(),
                      ),
                      const SizedBox(height: 20),
                      _NetworkActivityCard(
                        onViewDetails: () => onNavigateToTab(1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Drawer _buildDrawer(BuildContext context) {
    final items = <_NavItem>[
      const _NavItem(Icons.monitor_heart_outlined, 'Monitor'),
      const _NavItem(Icons.map_outlined, 'Map'),
      const _NavItem(Icons.notifications_none_rounded, 'Alerts'),
      const _NavItem(Icons.settings_outlined, 'Settings'),
    ];

    return Drawer(
      backgroundColor: AppColors.bgTop,
      child: SafeArea(
        child: ListView(
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'CyberGuard AI',
                style: TextStyle(
                  color: AppColors.cyan,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (int i = 0; i < items.length; i++)
              ListTile(
                leading: Icon(items[i].icon, color: AppColors.textSecondary),
                title: Text(items[i].label,
                    style: const TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  Navigator.of(context).pop();
                  onNavigateToTab(i + 1);
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Top bar
// ─────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final VoidCallback onMenuTap;
  final VoidCallback onNotificationTap;
  final int notificationCount;

  const _TopBar({
    required this.onMenuTap,
    required this.onNotificationTap,
    this.notificationCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: IconButton(
              onPressed: onMenuTap,
              icon: const Icon(Icons.menu_rounded,
                  color: AppColors.textPrimary, size: 28),
            ),
          ),
          Expanded(
            child: Center(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                  children: [
                    TextSpan(
                      text: 'CyberGuard ',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                    TextSpan(
                      text: 'AI',
                      style: TextStyle(color: AppColors.cyan),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                IconButton(
                  onPressed: onNotificationTap,
                  icon: const Icon(Icons.notifications_none_rounded,
                      color: AppColors.textPrimary, size: 28),
                ),
                if (notificationCount > 0)
                  Positioned(
                    top: 6,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      decoration: const BoxDecoration(
                        color: AppColors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$notificationCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Header and stat cards, built from the threats stored in the backend.
class _Summary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final all = Backend.instance.threats;
    final now = DateTime.now();
    final today = all
        .where((t) =>
            t.time.year == now.year &&
            t.time.month == now.month &&
            t.time.day == now.day)
        .toList();
    final penalty =
        today.fold<int>(0, (sum, t) => sum + (t.risk >= 80 ? 10 : 5));
    final score = (100 - penalty).clamp(0, 100);

    return Column(
      children: [
        _SecurityHeader(threatsToday: today.length),
        const SizedBox(height: 24),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.verified_user_rounded,
                  value: '$score',
                  title: 'Security Score',
                  accent: AppColors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.warning_amber_rounded,
                  value: '${today.length}',
                  title: 'Threats Today',
                  accent: AppColors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.public_rounded,
                  value: '${all.length}',
                  title: 'Total Threats',
                  accent: AppColors.cyan,
                  valueColor: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Security status (shield + title + subtitle)
// ─────────────────────────────────────────────
class _SecurityHeader extends StatelessWidget {
  final int threatsToday;

  const _SecurityHeader({required this.threatsToday});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final shieldSize = (width * 0.26).clamp(80.0, 130.0);

    return Column(
      children: [
        Container(
          width: shieldSize * 1.3,
          height: shieldSize * 1.3,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.green.withOpacity(0.35),
                blurRadius: 40,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF5CFFA8), Color(0xFF12A853)],
                ).createShader(rect),
                child: Icon(Icons.shield_rounded,
                    size: shieldSize, color: Colors.white),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: shieldSize * 0.04),
                child: Icon(Icons.check_rounded,
                    size: shieldSize * 0.5, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          threatsToday == 0 ? 'System Secure' : 'Threats Detected',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          threatsToday == 0
              ? 'No threats detected today'
              : 'Check the Alerts tab',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Stat card
// ─────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String title;
  final Color accent;
  final Color? valueColor;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.title,
    required this.accent,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withOpacity(0.12), AppColors.card],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: accent, size: 28),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? accent,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Network activity card (heading, live, chart, button)
// ─────────────────────────────────────────────
class _NetworkActivityCard extends StatefulWidget {
  final VoidCallback onViewDetails;

  const _NetworkActivityCard({required this.onViewDetails});

  @override
  State<_NetworkActivityCard> createState() => _NetworkActivityCardState();
}

class _NetworkActivityCardState extends State<_NetworkActivityCard> {
  /// Threats detected in each of the last 12 hours.
  List<double> get _data {
    final now = DateTime.now();
    final data = List<double>.filled(12, 0);
    for (final t in Backend.instance.threats) {
      final hours = now.difference(t.time).inHours;
      if (hours >= 0 && hours < 12) data[11 - hours]++;
    }
    return data;
  }

  double get _maxY {
    final peak = _data.fold<double>(0, (a, b) => a > b ? a : b);
    return peak < 10 ? 10 : (peak / 10).ceil() * 10;
  }

  @override
  void initState() {
    super.initState();
    Backend.instance.addListener(_update);
  }

  @override
  void dispose() {
    Backend.instance.removeListener(_update);
    super.dispose();
  }

  void _update() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Threats, last 12 hours',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.green.withOpacity(0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Live',
                style: TextStyle(
                  color: AppColors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 30,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final v in [_maxY, _maxY / 2, 0])
                        Text('${v.round()}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomPaint(
                    painter: _LineChartPainter(data: _data, maxY: _maxY),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _GradientButton(
              label: 'View Details', onTap: widget.onViewDetails),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _GradientButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 50,
        decoration: BoxDecoration(
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Line chart painter (no external package)
// ─────────────────────────────────────────────
class _LineChartPainter extends CustomPainter {
  final List<double> data;
  final double maxY;

  _LineChartPainter({required this.data, required this.maxY});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    // Grid lines (20k, 10k, 0)
    final grid = Paint()
      ..color = AppColors.cardBorder.withOpacity(0.5)
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final stepX = size.width / (data.length - 1);
    final points = <Offset>[
      for (int i = 0; i < data.length; i++)
        Offset(
          i * stepX,
          size.height - (data[i] / maxY).clamp(0.0, 1.0) * size.height,
        ),
    ];

    // Smooth curve
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      line.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Area fill under the curve
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.cyan.withOpacity(0.35),
            AppColors.cyan.withOpacity(0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    // Glow
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.cyan.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Line
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // End dot
    canvas.drawCircle(points.last, 4, Paint()..color = Colors.white);
    canvas.drawCircle(
        points.last, 7, Paint()..color = AppColors.cyan.withOpacity(0.3));
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.data != data || old.maxY != maxY;
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}
