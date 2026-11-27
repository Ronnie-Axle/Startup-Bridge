import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';

class HomeScreen extends StatelessWidget {
  final String startupId;

  const HomeScreen({super.key, this.startupId = 'demo-startup'});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                  horizontal: AppTokens.pagePad(
                      MediaQuery.sizeOf(context).width)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Greeting ──────────────────────────────────────────
                  Text('Good morning, Founder 👋',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: AppTokens.textSecond)),
                  const SizedBox(height: AppTokens.sp4),
                  Text('Kampala FinTech Ltd',
                      style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppTokens.sp20),

                  // ── KPI banner ────────────────────────────────────────
                  _KpiBanner(),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Quick actions ─────────────────────────────────────
                  Text('Quick Actions',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppTokens.sp12),
                  _QuickActionGrid(startupId: startupId),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Recent activity ───────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Recent Activity',
                          style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () =>
                            context.go('/docs?startupId=$startupId'),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sp8),
                  ..._recent.map((r) => _ActivityTile(item: r)),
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

// ── KPI banner ────────────────────────────────────────────────────────────────

class _KpiBanner extends StatelessWidget {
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
          Text('Compliance Readiness',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const Spacer(),
          StatusBadge.inReview(),
        ]),
        const SizedBox(height: AppTokens.sp12),
        const Text('68%',
            style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 1)),
        const SizedBox(height: AppTokens.sp8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: 0.68,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            valueColor:
                const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        const SizedBox(height: AppTokens.sp16),
        Row(children: [
          _KpiChip(icon: Icons.shield, label: '3 Active Filings'),
          const SizedBox(width: AppTokens.sp8),
          _KpiChip(
              icon: Icons.warning_amber_rounded, label: '2 Actions Needed'),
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
      _QA(Icons.upload_file, 'Upload Document',    AppTokens.brand,          () => context.go('/docs/upload/$startupId')),
      _QA(Icons.shield,      'Compliance Status',  AppTokens.statusGreen,    () => context.go('/compliance?startupId=$startupId')),
      _QA(Icons.business,    'Regulatory Desks',   AppTokens.statusAmber,    () => context.go('/compliance?startupId=$startupId')),
      _QA(Icons.handshake,   'Investor Matching',  const Color(0xFF7C3AED),  () => context.go('/investors?startupId=$startupId')),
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
                width: 36, height: 36,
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
  const _ActivityItem(this.icon, this.color, this.title, this.subtitle, this.time);
}

const _recent = [
  _ActivityItem(Icons.smart_toy,    AppTokens.brand,       'AI Analysis Complete', 'Business Plan 2026.pdf — 3 desks identified', '2h ago'),
  _ActivityItem(Icons.upload_file,  AppTokens.statusGreen, 'Document Uploaded',    'Certificate of Incorporation uploaded',       '1d ago'),
  _ActivityItem(Icons.warning_amber_rounded, AppTokens.statusAmber, 'Action Required', 'NEMA: EIA report missing',                '2d ago'),
];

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
            width: 36, height: 36,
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
              style: const TextStyle(
                  fontSize: 11, color: AppTokens.textSecond)),
        ]),
      );
}
