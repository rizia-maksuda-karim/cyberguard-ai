import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/mock_data.dart';
import '../../core/theme.dart';

// 72 x 28 world land mask: lon -180..180, lat 80..-60 (5° per cell).
const List<String> _land = [
  '......................##########........................#...............',
  '..............##..#.....########.................############...........',
  '...################.###..#####...........###############################',
  '...###############........##.............##############################.',
  '....#....########...####................########################..##....',
  '..........###############.........##.###########################........',
  '...........#############...........#############################........',
  '...........###########............###...######################..........',
  '...........##########.............#......###################...#........',
  '.............#######..............#####....#################............',
  '.............####................#############.#############............',
  '..............###................##########.####..#########.............',
  '................##...............##############....##..##...............',
  '..................#..............############......#....##..#...........',
  '....................#####.........############..........................',
  '....................######............#######.............##............',
  '....................########..........######..............#....#........',
  '....................#########..........#####..............#.....#.......',
  '.....................#######..........######..................###.......',
  '......................######..........#####..#...............####.......',
  '......................######...........####..#.............#######......',
  '......................####.............####................########.....',
  '......................####..............##.................##.####......',
  '.....................####.............................................#.',
  '.....................##...............................................#.',
  '.....................##.................................................',
  '.....................#..................................................',
  '........................................................................',
];

// ─────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────
class AttackMapPage extends StatefulWidget {
  /// Called when the back arrow is pressed.
  /// If null, the screen tries Navigator.maybePop().
  final VoidCallback? onBack;

  const AttackMapPage({super.key, this.onBack});

  @override
  State<AttackMapPage> createState() => _AttackMapPageState();
}

class _AttackMapPageState extends State<AttackMapPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _fullMap = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _back() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildMap()),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: _fullMap
                    ? const SizedBox(width: double.infinity)
                    : const _CountryCard(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: IconButton(
              onPressed: _back,
              icon: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.textPrimary, size: 26),
            ),
          ),
          const Expanded(
            child: Text(
              'Attack Map (demo data)',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: IconButton(
              onPressed: () => setState(() => _fullMap = !_fullMap),
              icon: Icon(
                _fullMap
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                color: AppColors.textPrimary,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = math.min(c.maxHeight, w * 0.62);
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: CustomPaint(
              painter: _MapPainter(_anim),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// World map painter (dotted land + animated attacks)
// ─────────────────────────────────────────────
class _MapPainter extends CustomPainter {
  final Animation<double> anim;

  _MapPainter(this.anim) : super(repaint: anim);

  Offset _project(Offset lonLat, Size s) {
    final x = (lonLat.dx + 180) / 360 * s.width;
    final y = (80 - lonLat.dy) / 140 * s.height;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cols = _land.first.length;
    final rows = _land.length;
    final cw = size.width / cols;
    final ch = size.height / rows;

    // Faint grid
    final grid = Paint()
      ..color = AppColors.cardBorder.withOpacity(0.25)
      ..strokeWidth = 1;
    for (int i = 0; i <= 6; i++) {
      final y = size.height * i / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (int i = 0; i <= 12; i++) {
      final x = size.width * i / 12;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }

    // Land dots
    final dot = Paint()..color = AppColors.mapDot.withOpacity(0.75);
    final r = math.min(cw, ch) * 0.34;
    for (int y = 0; y < rows; y++) {
      final row = _land[y];
      for (int x = 0; x < cols; x++) {
        if (row[x] == '#') {
          canvas.drawCircle(Offset((x + 0.5) * cw, (y + 0.5) * ch), r, dot);
        }
      }
    }

    final t = anim.value;
    final target = _project(MockData.serverLocation, size);

    // Attack arcs with travelling dots
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.red.withOpacity(0.45);

    for (int i = 0; i < MockData.attackSources.length; i++) {
      final from = _project(MockData.attackSources[i], size);
      if ((from - target).distance < 8) continue;

      final mid = Offset((from.dx + target.dx) / 2, (from.dy + target.dy) / 2);
      final lift = (from - target).distance * 0.35;
      final ctrl = Offset(mid.dx, mid.dy - lift);

      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, target.dx, target.dy),
        arcPaint,
      );

      final p = (t + i / MockData.attackSources.length) % 1.0;
      final inv = 1 - p;
      final pos = Offset(
        inv * inv * from.dx + 2 * inv * p * ctrl.dx + p * p * target.dx,
        inv * inv * from.dy + 2 * inv * p * ctrl.dy + p * p * target.dy,
      );
      canvas.drawCircle(
          pos, 4, Paint()..color = AppColors.red.withOpacity(0.35));
      canvas.drawCircle(pos, 2, Paint()..color = Colors.white);
    }

    // Pulsing attack points
    for (int i = 0; i < MockData.attackSources.length; i++) {
      final pt = _project(MockData.attackSources[i], size);
      final phase = (t * 2 + i * 0.13) % 1.0;

      canvas.drawCircle(
        pt,
        4 + 12 * phase,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.red.withOpacity((1 - phase) * 0.7),
      );
      canvas.drawCircle(
        pt,
        7,
        Paint()
          ..color = AppColors.red.withOpacity(0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(pt, 3, Paint()..color = AppColors.red);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => false;
}

// ─────────────────────────────────────────────
// Bottom card: Attack by Country
// ─────────────────────────────────────────────
class _CountryCard extends StatelessWidget {
  const _CountryCard();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final donutSize = (width * 0.32).clamp(96.0, 140.0);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Attack by Country',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => SizedBox(
                  width: donutSize,
                  height: donutSize,
                  child: CustomPaint(
                    painter: _DonutPainter(MockData.countries, v),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Total',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              )),
                          Text('Attacks',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    for (int i = 0; i < MockData.countries.length; i++) ...[
                      _CountryRow(stat: MockData.countries[i]),
                      if (i != MockData.countries.length - 1)
                        const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  final CountryStat stat;

  const _CountryRow({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: stat.flag.isEmpty
                ? stat.color.withOpacity(0.25)
                : AppColors.bgTop,
            border: Border.all(color: stat.color, width: 1.5),
          ),
          child: stat.flag.isEmpty
              ? Icon(Icons.public_rounded, size: 16, color: stat.color)
              : Text(stat.flag, style: const TextStyle(fontSize: 14)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            stat.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          '${stat.percent.toStringAsFixed(1)}%',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Donut chart painter (no external package)
// ─────────────────────────────────────────────
class _DonutPainter extends CustomPainter {
  final List<CountryStat> data;
  final double progress; // 0..1 intro animation

  _DonutPainter(this.data, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.14;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    // Track
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.cardBorder.withOpacity(0.35),
    );

    final total = data.fold<double>(0, (sum, e) => sum + e.percent);
    const gap = 0.05; // radians between segments
    double start = -math.pi / 2;

    for (final e in data) {
      final full = e.percent / total * math.pi * 2;
      final sweep = math.max(0.0, full - gap) * progress;
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = e.color,
      );
      start += full;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.data != data;
}
