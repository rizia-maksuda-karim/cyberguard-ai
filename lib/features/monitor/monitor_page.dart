import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../../core/backend.dart';
import '../../core/mock_data.dart';
import '../../core/theme.dart';
import '../../core/threat_details_sheet.dart';

String _timeAgo(DateTime t) {
  final s = DateTime.now().difference(t).inSeconds;
  if (s < 60) return '${s < 0 ? 0 : s} sec ago';
  if (s < 3600) return '${s ~/ 60} min ago';
  return '${s ~/ 3600} hr ago';
}

String _hms(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

class MonitorPage extends StatefulWidget {
  const MonitorPage({super.key});

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  int _tab = 0;
  Timer? _tick;

  List<ThreatEvent> get _events => Backend.instance.threats;

  List<String> get _types {
    final types = {for (final e in _events) e.type}.toList();
    return types.isEmpty ? ['Web Attack'] : types.take(4).toList();
  }

  @override
  void initState() {
    super.initState();
    Backend.instance.addListener(_update);
    // Refresh the "x sec ago" labels every second.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _update());
  }

  @override
  void dispose() {
    _tick?.cancel();
    Backend.instance.removeListener(_update);
    super.dispose();
  }

  void _update() {
    if (mounted) setState(() {});
  }

  void _openDetails(ThreatEvent e) {
    showThreatDetailsSheet(
      context,
      attackType: e.type == 'Normal' ? 'Normal Traffic' : e.type,
      ip: e.ip,
      risk: e.risk,
      country: e.country,
      reasons: e.reasons,
      color: e.severity.color,
    );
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
              const _Header(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: _TabSwitcher(
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  sizing: StackFit.expand,
                  children: [
                    _buildFeed(),
                    _buildStats(),
                    _buildLogs(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Tab 1: Live Feed ──
  Widget _buildFeed() {
    if (_events.isEmpty) {
      return const Center(
        child: Text('No threats detected yet',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return RefreshIndicator(
      onRefresh: Backend.instance.refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: _events.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _EventCard(
          event: _events[i],
          onTap: () => _openDetails(_events[i]),
        ),
      ),
    );
  }

  // ── Tab 2: Statistics ──
  Widget _buildStats() {
    final types = _types;
    final counts = <int>[
      for (final type in types) _events.where((e) => e.type == type).length,
    ];
    final critical =
        _events.where((e) => e.severity == AlertSeverity.critical).length;
    final warning =
        _events.where((e) => e.severity == AlertSeverity.warning).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                  value: '${_events.length}',
                  label: 'Events',
                  color: AppColors.cyan),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStat(
                  value: '$critical',
                  label: 'Critical',
                  color: AppColors.red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStat(
                  value: '$warning',
                  label: 'Warning',
                  color: AppColors.orange),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Attacks by Type',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _BarChart(
                labels: types,
                values: counts,
                colors: const [
                  AppColors.orange,
                  AppColors.red,
                  AppColors.purple,
                  AppColors.cyan,
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Tab 3: Logs ──
  Widget _buildLogs() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in _events)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontFamily: 'monospace',
                      ),
                      children: [
                        TextSpan(
                          text: '[${_hms(e.time)}] ',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                        TextSpan(
                          text: '${e.ip} ',
                          style: const TextStyle(color: AppColors.textPrimary),
                        ),
                        TextSpan(
                          text: '${e.type} ',
                          style: const TextStyle(color: AppColors.info),
                        ),
                        TextSpan(
                          text: '${e.risk}/100',
                          style: TextStyle(
                            color: e.severity.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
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
// Header: pulse icon + title + Live dot
// ─────────────────────────────────────────────
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          const Icon(Icons.monitor_heart_outlined,
              color: AppColors.cyan, size: 28),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Live Threat Monitor',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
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
                    color: AppColors.green.withOpacity(0.7), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Live',
            style: TextStyle(
              color: AppColors.green,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Tabs: Live Feed | Statistics | Logs
// ─────────────────────────────────────────────
class _TabSwitcher extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _TabSwitcher({required this.selected, required this.onChanged});

  static const _labels = ['Live Feed', 'Statistics', 'Logs'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          for (int i = 0; i < _labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: i == selected ? AppColors.accentGradient : null,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == selected
                        ? [
                            BoxShadow(
                              color: AppColors.cyan.withOpacity(0.3),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    _labels[i],
                    style: TextStyle(
                      color: i == selected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Event card
// ─────────────────────────────────────────────
class _EventCard extends StatelessWidget {
  final ThreatEvent event;
  final VoidCallback onTap;

  const _EventCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = event.severity.color;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [color.withOpacity(0.10), AppColors.card],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(event.severity.icon, color: color, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _timeAgo(event.time),
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'IP: ${event.ip}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Statistics widgets
// ─────────────────────────────────────────────
class _MiniStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _MiniStat({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.12), AppColors.card],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<String> labels;
  final List<int> values;
  final List<Color> colors;

  const _BarChart({
    required this.labels,
    required this.values,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = values.reduce(max);
    const maxBarHeight = 140.0;

    return SizedBox(
      height: 210,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${values[i]}',
                    style: TextStyle(
                      color: colors[i],
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    height: maxValue == 0
                        ? 0
                        : maxBarHeight * values[i] / maxValue,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [colors[i], colors[i].withOpacity(0.35)],
                      ),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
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
