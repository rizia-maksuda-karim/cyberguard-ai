import 'package:flutter/material.dart';

import '../../core/backend.dart';
import '../../core/mock_data.dart';
import '../../core/theme.dart';
import '../../core/threat_details_sheet.dart';

// ─────────────────────────────────────────────
// Controller (shared with the bottom-nav badge and the Home bell)
// ─────────────────────────────────────────────
class AlertsController extends ChangeNotifier {
  AlertsController() {
    Backend.instance.addListener(notifyListeners);
  }

  final Set<int> _read = {};
  final Map<AlertItem, int> _ids = {};

  List<AlertItem> get items {
    _ids.clear();
    return [
      for (final t in Backend.instance.threats) _toAlert(t),
    ];
  }

  AlertItem _toAlert(ThreatEvent t) {
    final age = DateTime.now().difference(t.time);
    final item = AlertItem(
      title: t.severity == AlertSeverity.critical
          ? 'Critical Alert'
          : t.severity == AlertSeverity.warning
              ? 'Warning'
              : 'Info',
      message: t.type,
      ip: t.ip,
      ago: age.inMinutes < 60
          ? '${age.inMinutes < 0 ? 0 : age.inMinutes}m ago'
          : age.inHours < 24
              ? '${age.inHours}h ago'
              : '${age.inDays}d ago',
      severity: t.severity,
      color: t.severity.color,
      risk: t.risk,
      country: t.country,
      reasons: t.reasons,
      read: _read.contains(t.id),
    );
    _ids[item] = t.id;
    return item;
  }

  int get unreadCount =>
      Backend.instance.threats.where((t) => !_read.contains(t.id)).length;

  void markRead(AlertItem a) {
    final id = _ids[a];
    if (id != null && _read.add(id)) notifyListeners();
  }

  @override
  void dispose() {
    Backend.instance.removeListener(notifyListeners);
    super.dispose();
  }
}

// ─────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────
class AlertsPage extends StatefulWidget {
  final AlertsController controller;

  /// Called when the back arrow is pressed.
  /// If null, the screen tries Navigator.maybePop().
  final VoidCallback? onBack;

  const AlertsPage({super.key, required this.controller, this.onBack});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  AlertSeverity? _filter; // null = show all

  void _back() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _openFilter() {
    const options = <String, AlertSeverity?>{
      'All': null,
      'Critical': AlertSeverity.critical,
      'Warning': AlertSeverity.warning,
      'Info': AlertSeverity.info,
    };

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Filter by severity',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (final entry in options.entries)
              ListTile(
                title: Text(entry.key,
                    style: const TextStyle(color: AppColors.textPrimary)),
                trailing: _filter == entry.value
                    ? const Icon(Icons.check_rounded, color: AppColors.cyan)
                    : null,
                onTap: () {
                  setState(() => _filter = entry.value);
                  Navigator.of(ctx).pop();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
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
              _buildHeader(),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, _) {
                    final list = widget.controller.items
                        .where((a) => _filter == null || a.severity == _filter)
                        .toList();

                    if (list.isEmpty) {
                      return const Center(
                        child: Text('No alerts for this filter',
                            style: TextStyle(color: AppColors.textSecondary)),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final a = list[i];
                        return _AlertCard(
                          alert: a,
                          onTap: () {
                            widget.controller.markRead(a);
                            showThreatDetailsSheet(
                              context,
                              attackType: a.message,
                              ip: a.ip,
                              risk: a.risk,
                              country: a.country,
                              reasons: a.reasons,
                              color: a.color,
                            );
                          },
                        );
                      },
                    );
                  },
                ),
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
              'Alerts',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  onPressed: _openFilter,
                  icon: const Icon(Icons.filter_alt_outlined,
                      color: AppColors.textPrimary, size: 26),
                ),
                if (_filter != null)
                  Positioned(
                    top: 10,
                    right: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.cyan, shape: BoxShape.circle),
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

// ─────────────────────────────────────────────
// Alert card
// ─────────────────────────────────────────────
class _AlertCard extends StatelessWidget {
  final AlertItem alert;
  final VoidCallback onTap;

  const _AlertCard({required this.alert, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = alert.color;
    final unread = !alert.read;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                color.withOpacity(unread ? 0.25 : 0.10),
                AppColors.card,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(unread ? 0.9 : 0.35),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(alert.icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            alert.title,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert.message,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'from ${alert.ip}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    Text(
                      alert.ago,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

