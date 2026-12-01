import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

class HomeScreen extends StatefulWidget {
  final String startupId;
  final StartupRepository? startupRepository;

  const HomeScreen({
    super.key,
    this.startupId = '',
    this.startupRepository,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final StartupRepository _repository;
  Map<String, dynamic>? _dashboard;
  bool _loading = true;
  String? _loadError;
  bool _noStartup = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.startupRepository ?? StartupRepository.fromEnv();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _noStartup = false;
    });
    try {
      final data = await _repository.getMyDashboard();
      if (!mounted) return;
      setState(() {
        _dashboard = data;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (error.response?.statusCode == 404) {
          _noStartup = true;
        } else {
          final data = error.response?.data;
          String? detail;
          if (data is Map && data['detail'] is String) {
            detail = data['detail'] as String;
          }
          _loadError = detail ?? 'Something went wrong. Please try again.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTokens.canvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_noStartup) {
      return Scaffold(
        backgroundColor: AppTokens.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.sp24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.rocket_launch_outlined,
                    size: 48, color: AppTokens.textSecond),
                const SizedBox(height: AppTokens.sp16),
                const Text('No startup profile yet',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: AppTokens.sp16),
                FilledButton(
                  onPressed: () => context.go('/register'),
                  child: const Text('Register Your Startup'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: AppTokens.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.sp24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off,
                    size: 48, color: AppTokens.textSecond),
                const SizedBox(height: AppTokens.sp16),
                Text(_loadError!, textAlign: TextAlign.center),
                const SizedBox(height: AppTokens.sp16),
                FilledButton(
                  onPressed: _load,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final dashboard = _dashboard ?? const <String, dynamic>{};
    final startup = (dashboard['startup'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final compliance =
        (dashboard['compliance'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final activity = dashboard['activity'] as List? ?? const [];

    final startupName = (startup['name'] as String?) ?? 'Your Startup';
    final resolvedStartupId = (startup['id'] as String?) ?? widget.startupId;

    final readiness = (compliance['readiness'] as num?)?.toDouble() ?? 0.0;
    final activeFilings = (compliance['active_filings'] as num?)?.toInt() ?? 0;
    final actionsNeeded = (compliance['actions_needed'] as num?)?.toInt() ?? 0;
    final status = (compliance['status'] as String?) ?? 'pending';

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.sp8),
            child: GestureDetector(
              onTap: () => context.go('/profile'),
              child: const CircleAvatar(
                radius: 16,
                backgroundColor: AppTokens.tintLight,
                child: Icon(Icons.person, size: 18, color: AppTokens.brand),
              ),
            ),
          ),
        ],
      ),
      body: PageWrapper(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppTokens.sp16),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal:
                      AppTokens.pagePad(MediaQuery.sizeOf(context).width)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Greeting ──────────────────────────────────────────
                  Text('Good morning, Founder 👋',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: AppTokens.textSecond)),
                  const SizedBox(height: AppTokens.sp4),
                  Text(startupName, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppTokens.sp20),

                  // ── KPI banner ────────────────────────────────────────
                  _KpiBanner(
                    readiness: readiness,
                    activeFilings: activeFilings,
                    actionsNeeded: actionsNeeded,
                    status: status,
                  ),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Quick actions ─────────────────────────────────────
                  Text('Quick Actions', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppTokens.sp12),
                  _QuickActionGrid(startupId: resolvedStartupId),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Recent activity ───────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Recent Activity',
                          style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () =>
                            context.go('/docs?startupId=$resolvedStartupId'),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sp8),
                  if (activity.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppTokens.sp8),
                      child: Text('No recent activity yet.',
                          style: TextStyle(
                              fontSize: 12, color: AppTokens.textSecond)),
                    )
                  else
                    ...activity.map((raw) {
                      final item = (raw as Map).cast<String, dynamic>();
                      final (icon, color) =
                          _activityVisual(item['kind'] as String?);
                      return _ActivityTile(
                        item: _ActivityItem(
                          icon,
                          color,
                          (item['title'] as String?) ?? '',
                          (item['subtitle'] as String?) ?? '',
                          _datePart(item['at']),
                        ),
                      );
                    }),
                  const SizedBox(height: AppTokens.sp32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Maps an activity `kind` to its icon and accent colour.
(IconData, Color) _activityVisual(String? kind) {
  switch (kind) {
    case 'document':
      return (Icons.upload_file, AppTokens.statusGreen);
    case 'compliance':
      return (Icons.shield, AppTokens.brand);
    case 'investor':
      return (Icons.handshake, const Color(0xFF7C3AED));
    default:
      return (Icons.info_outline, AppTokens.brand);
  }
}

/// Returns the date portion (before 'T') of an ISO timestamp string.
String _datePart(dynamic at) {
  if (at is String && at.isNotEmpty) {
    return at.split('T').first;
  }
  return '';
}

// ── KPI banner ────────────────────────────────────────────────────────────────

class _KpiBanner extends StatelessWidget {
  final double readiness;
  final int activeFilings;
  final int actionsNeeded;
  final String status;

  const _KpiBanner({
    required this.readiness,
    required this.activeFilings,
    required this.actionsNeeded,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.sp20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTokens.brand, Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppTokens.card,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Compliance Readiness',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const Spacer(),
          StatusBadge.fromStatus(status),
        ]),
        const SizedBox(height: AppTokens.sp12),
        Text('${(readiness * 100).round()}%',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 1)),
        const SizedBox(height: AppTokens.sp8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: readiness,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        const SizedBox(height: AppTokens.sp16),
        Row(children: [
          _KpiChip(icon: Icons.shield, label: '$activeFilings Active Filings'),
          const SizedBox(width: AppTokens.sp8),
          _KpiChip(
              icon: Icons.warning_amber_rounded,
              label: '$actionsNeeded Actions Needed'),
        ]),
      ]),
    );
  }
}

class _KpiChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _KpiChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp10, vertical: AppTokens.sp4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: AppTokens.chip,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: AppTokens.sp4),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ]),
      );
}

// ── Quick action grid ─────────────────────────────────────────────────────────

class _QuickActionGrid extends StatelessWidget {
  final String startupId;

  const _QuickActionGrid({required this.startupId});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QA(Icons.upload_file, 'Upload Document', AppTokens.brand,
          () => context.go('/docs/upload/$startupId')),
      _QA(Icons.shield, 'Compliance Status', AppTokens.statusGreen,
          () => context.go('/compliance?startupId=$startupId')),
      _QA(Icons.business, 'Regulatory Desks', AppTokens.statusAmber,
          () => context.go('/compliance?startupId=$startupId')),
      _QA(Icons.handshake, 'Investor Matching', const Color(0xFF7C3AED),
          () => context.go('/investors?startupId=$startupId')),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppTokens.sp12,
      crossAxisSpacing: AppTokens.sp12,
      childAspectRatio: 1.6,
      children: actions.map((a) => _QACard(qa: a)).toList(),
    );
  }
}

class _QA {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QA(this.icon, this.label, this.color, this.onTap);
}

class _QACard extends StatelessWidget {
  final _QA qa;
  const _QACard({required this.qa});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: qa.onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTokens.sp16),
          decoration: BoxDecoration(
            color: AppTokens.surface,
            borderRadius: AppTokens.card,
            border: Border.all(color: AppTokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: qa.color.withValues(alpha: 0.1),
                  borderRadius: AppTokens.sm,
                ),
                child: Icon(qa.icon, size: 20, color: qa.color),
              ),
              const SizedBox(height: AppTokens.sp8),
              Text(qa.label,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.textPrimary),
                  maxLines: 2),
            ],
          ),
        ),
      );
}

// ── Recent activity ───────────────────────────────────────────────────────────

class _ActivityItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String time;
  _ActivityItem(this.icon, this.color, this.title, this.subtitle, this.time);
}

class _ActivityTile extends StatelessWidget {
  final _ActivityItem item;
  const _ActivityTile({required this.item});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp8),
        padding: const EdgeInsets.all(AppTokens.sp12),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: AppTokens.sm,
            ),
            child: Icon(item.icon, size: 18, color: item.color),
          ),
          const SizedBox(width: AppTokens.sp12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                Text(item.subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppTokens.textSecond),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(item.time,
              style:
                  const TextStyle(fontSize: 11, color: AppTokens.textSecond)),
        ]),
      );
}
