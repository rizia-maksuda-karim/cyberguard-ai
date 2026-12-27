import 'package:flutter/material.dart';

import '../features/alerts/alerts_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/map/attack_map_page.dart';
import '../features/monitor/monitor_page.dart';
import '../features/settings/settings_page.dart';
import 'theme.dart';

/// Bottom navigation shell: Home, Monitor, Map, Alerts, Settings.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final AlertsController _alerts = AlertsController();

  @override
  void dispose() {
    _alerts.dispose();
    super.dispose();
  }

  void _goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(onNavigateToTab: _goTo, alerts: _alerts),
      const MonitorPage(),
      AttackMapPage(onBack: () => _goTo(0)),
      AlertsPage(controller: _alerts, onBack: () => _goTo(0)),
      const SettingsPage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgTop,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: ListenableBuilder(
        listenable: _alerts,
        builder: (context, _) => _BottomNav(
          currentIndex: _index,
          onTap: _goTo,
          alertsBadge: _alerts.unreadCount,
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int alertsBadge;

  const _BottomNav({
    required this.currentIndex,
    required this.onTap,
    this.alertsBadge = 0,
  });

  static const List<_NavItem> _items = [
    _NavItem(Icons.home_rounded, 'Home'),
    _NavItem(Icons.monitor_heart_outlined, 'Monitor'),
    _NavItem(Icons.map_outlined, 'Map'),
    _NavItem(Icons.notifications_none_rounded, 'Alerts'),
    _NavItem(Icons.settings_outlined, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navBg,
        border: Border(
          top: BorderSide(color: AppColors.cardBorder.withOpacity(0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              for (int i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _NavBadge(
                            count: i == 3 ? alertsBadge : 0,
                            child: Icon(
                            _items[i].icon,
                            size: 24,
                            color: i == currentIndex
                                ? AppColors.cyan
                                : AppColors.textSecondary,
                            shadows: i == currentIndex
                                ? [
                                    Shadow(
                                      color: AppColors.cyan.withOpacity(0.8),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : null,
                          ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: i == currentIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: i == currentIndex
                                  ? AppColors.cyan
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Small red badge on top of an icon
// ─────────────────────────────────────────────
class _NavBadge extends StatelessWidget {
  final int count;
  final Widget child;

  const _NavBadge({required this.count, required this.child});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -6,
          right: -10,
          child: Container(
            padding: const EdgeInsets.all(3),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            decoration: const BoxDecoration(
              color: AppColors.red,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
