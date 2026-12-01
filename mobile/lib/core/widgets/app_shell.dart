import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

class _Dest {
  final String route;
  final String label;
  final IconData icon;
  final IconData selected;
  const _Dest(this.route, this.label, this.icon, this.selected);
}

const _dests = [
  _Dest('/', 'Home', Icons.home_outlined, Icons.home),
  _Dest('/docs', 'Documents', Icons.folder_outlined, Icons.folder),
  _Dest('/compliance', 'Compliance', Icons.shield_outlined, Icons.shield),
  _Dest('/investors', 'Investors', Icons.handshake_outlined, Icons.handshake),
  _Dest('/profile', 'Profile', Icons.person_outline, Icons.person),
];

/// Responsive shell. ShellRoute passes [child]; shell draws the
/// navigation chrome and constrains the content column on wide viewports.
class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  int _idx(String loc) {
    for (var i = _dests.length - 1; i >= 0; i--) {
      if (loc.startsWith(_dests[i].route) &&
          (_dests[i].route != '/' || loc == '/')) {
        return i;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _idx(loc);
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    if (wide) {
      return Scaffold(
        backgroundColor: AppTokens.canvas,
        body: Row(children: [
          _SideRail(
              selectedIndex: idx, onSelect: (i) => context.go(_dests[i].route)),
          const VerticalDivider(width: 1, color: AppTokens.border),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppTokens.contentMaxWidth),
                child: child,
              ),
            ),
          ),
        ]),
      );
    }

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: idx,
          onDestinationSelected: (i) => context.go(_dests[i].route),
          destinations: _dests
              .map((d) => NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selected),
                    label: d.label,
                  ))
              .toList(),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  const _SideRail({required this.selectedIndex, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Material(
        color: AppTokens.surface,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Brand header ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.sp20, AppTokens.sp24, AppTokens.sp20, AppTokens.sp20),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTokens.brand,
                  borderRadius: AppTokens.sm,
                ),
                child: const Icon(Icons.rocket_launch,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: AppTokens.sp12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Startup',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTokens.textPrimary,
                          height: 1.1)),
                  Text('Bridge',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTokens.brand,
                          height: 1.1)),
                ],
              ),
            ]),
          ),
          const Divider(height: 1, color: AppTokens.border),
          const SizedBox(height: AppTokens.sp8),

          // ── Nav items ─────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.sp12, vertical: AppTokens.sp4),
              itemCount: _dests.length,
              itemBuilder: (_, i) {
                final d = _dests[i];
                final selected = i == selectedIndex;
                return _RailItem(
                  dest: d,
                  selected: selected,
                  onTap: () => onSelect(i),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final _Dest dest;
  final bool selected;
  final VoidCallback onTap;
  const _RailItem(
      {required this.dest, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.sp4),
      child: Material(
        color: selected ? AppTokens.tintLight : Colors.transparent,
        borderRadius: AppTokens.button,
        child: InkWell(
          borderRadius: AppTokens.button,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
            child: Row(children: [
              Icon(
                selected ? dest.selected : dest.icon,
                size: 20,
                color: selected ? AppTokens.brand : AppTokens.textSecond,
              ),
              const SizedBox(width: AppTokens.sp12),
              Text(
                dest.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppTokens.brand : AppTokens.textPrimary,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
