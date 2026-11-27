import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';

/// Full startup pitch & detail view shown to investors/stakeholders.
class StartupDetailScreen extends StatelessWidget {
  final String startupId;
  const StartupDetailScreen({super.key, required this.startupId});

  // Demo data keyed by startupId — replace with API fetch in production
  static final _data = {
    'startup-1': _StartupDetail(
      id: 'startup-1',
      name: 'Kampala FinTech Ltd',
      tagline: 'Mobile-first finance for unbanked Ugandans',
      sector: 'Fintech',
      stage: 'MVP',
      location: 'Kampala, Uganda',
      founded: '2024',
      teamSize: 8,
      complianceStatus: 'in_review',
      readiness: 0.68,
      description:
          'Kampala FinTech connects Uganda\'s unbanked population to formal '
          'financial services through USSD, mobile money APIs, and micro-lending. '
          'We serve micro-entrepreneurs and rural households who are excluded from '
          'traditional banking, offering instant credit scoring, savings products, '
          'and payment infrastructure built on the Uganda National Interbank '
          'Settlement system.',
      fundingTarget: '\$500,000 Seed Round',
      useOfFunds:
          '40% product & engineering, 30% market expansion, 20% regulatory '
          'compliance, 10% operations.',
      desks: ['URSB', 'URA', 'BOU', 'FIA'],
      kpis: [
        ('Monthly Revenue Target', '\$50K / month by Q2 2027'),
        ('Active Users', '10,000 by March 2027'),
        ('Seed Round', '\$500K close target Q1 2027'),
      ],
      goals: [
        'Complete URSB full compliance submission',
        'Launch USSD pilot with 500 beta users',
        'Obtain BOU mobile money licence',
        'Close seed round (USD 500K)',
      ],
      stakeholders: [
        ('Investors', 'Angels, seed funds, impact investors focused on fintech'),
        ('Regulators', 'BOU licensing, FIA AML compliance, URA TIN'),
        ('Customers', 'Stanbic Bank Uganda API integration pilot'),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final detail = _data[startupId] ?? _data['startup-1']!;
    final theme  = Theme.of(context);
    final wide   = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;
    final hPad   = wide ? AppTokens.sp32 : AppTokens.sp16;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: Text(detail.name),
        actions: [
          IconButton(
            tooltip: 'Save to watchlist',
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: hPad, vertical: AppTokens.sp16),
        children: [
          // ── Identity banner ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(AppTokens.sp20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTokens.brand, Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: AppTokens.card,
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppTokens.sm,
                  ),
                  child: const Icon(Icons.business,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(width: AppTokens.sp16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(detail.name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    Text(detail.tagline,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                            height: 1.4)),
                  ]),
                ),
              ]),
              const SizedBox(height: AppTokens.sp14),
              Wrap(spacing: AppTokens.sp8, runSpacing: AppTokens.sp6,
                  children: [
                _WhiteChip(detail.sector),
                _WhiteChip(detail.stage),
                _WhiteChip(detail.location),
                _WhiteChip('Founded ${detail.founded}'),
                _WhiteChip('Team: ${detail.teamSize}'),
              ]),
              const SizedBox(height: AppTokens.sp14),
              Row(children: [
                StatusBadge.fromStatus(detail.complianceStatus),
                const SizedBox(width: AppTokens.sp12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                      'Compliance: ${(detail.readiness * 100).round()}%',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: detail.readiness,
                        minHeight: 5,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.25),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white),
                      ),
                    ),
                  ]),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Description ──────────────────────────────────────────────
          _Section(
            title: 'About',
            icon: Icons.info_outline,
            child: Text(detail.description,
                style: const TextStyle(
                    fontSize: 14,
                    color: AppTokens.textPrimary,
                    height: 1.6)),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── Funding ask ──────────────────────────────────────────────
          _Section(
            title: 'Funding Ask',
            icon: Icons.attach_money,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              _HighlightRow(Icons.flag, detail.fundingTarget,
                  AppTokens.brand),
              const SizedBox(height: AppTokens.sp10),
              Text(detail.useOfFunds,
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppTokens.textSecond,
                      height: 1.5)),
            ]),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── KPIs ─────────────────────────────────────────────────────
          _Section(
            title: 'Key Targets',
            icon: Icons.flag_outlined,
            child: Column(
              children: detail.kpis
                  .map((k) => Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
                        child: Row(children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: AppTokens.tintLight,
                              borderRadius: AppTokens.sm,
                            ),
                            child: const Icon(Icons.trending_up,
                                size: 18, color: AppTokens.brand),
                          ),
                          const SizedBox(width: AppTokens.sp12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                              Text(k.$1,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTokens.textPrimary)),
                              Text(k.$2,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTokens.textSecond)),
                            ]),
                          ),
                        ]),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── Goals ────────────────────────────────────────────────────
          _Section(
            title: 'Strategic Goals',
            icon: Icons.check_circle_outline,
            child: Column(
              children: detail.goals
                  .map((g) => Padding(
                        padding: const EdgeInsets.only(
                            bottom: AppTokens.sp8),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Icon(Icons.radio_button_unchecked,
                              size: 16, color: AppTokens.brand),
                          const SizedBox(width: AppTokens.sp8),
                          Expanded(
                            child: Text(g,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTokens.textPrimary,
                                    height: 1.4)),
                          ),
                        ]),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── Regulatory desks ─────────────────────────────────────────
          _Section(
            title: 'Regulatory Desks',
            icon: Icons.shield_outlined,
            child: Wrap(
              spacing: AppTokens.sp8,
              runSpacing: AppTokens.sp8,
              children: detail.desks
                  .map((d) => ActionChip(
                        label: Text(d),
                        avatar: const Icon(Icons.shield, size: 14),
                        onPressed: () {},
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── Stakeholders ─────────────────────────────────────────────
          _Section(
            title: 'Target Stakeholders',
            icon: Icons.people_outline,
            child: Column(
              children: detail.stakeholders
                  .map((s) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTokens.sp8),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Container(
                            width: 70,
                            child: Text(s.$1,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTokens.brand)),
                          ),
                          Expanded(
                            child: Text(s.$2,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTokens.textSecond,
                                    height: 1.4)),
                          ),
                        ]),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp32),

          // ── Primary CTA ──────────────────────────────────────────────
          FilledButton.icon(
            onPressed: () =>
                context.go('/startups/${detail.id}/connect'),
            icon: const Icon(Icons.send_outlined),
            label: const Text('Connect with this Startup'),
          ),
          const SizedBox(height: AppTokens.sp12),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.bookmark_outline),
            label: const Text('Save to Watchlist'),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _StartupDetail {
  final String id;
  final String name;
  final String tagline;
  final String sector;
  final String stage;
  final String location;
  final String founded;
  final int teamSize;
  final String complianceStatus;
  final double readiness;
  final String description;
  final String fundingTarget;
  final String useOfFunds;
  final List<String> desks;
  final List<(String, String)> kpis;
  final List<String> goals;
  final List<(String, String)> stakeholders;

  const _StartupDetail({
    required this.id,
    required this.name,
    required this.tagline,
    required this.sector,
    required this.stage,
    required this.location,
    required this.founded,
    required this.teamSize,
    required this.complianceStatus,
    required this.readiness,
    required this.description,
    required this.fundingTarget,
    required this.useOfFunds,
    required this.desks,
    required this.kpis,
    required this.goals,
    required this.stakeholders,
  });
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _Section(
      {required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppTokens.sp16),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.card,
          border: Border.all(color: AppTokens.border),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Row(children: [
            Icon(icon, size: 16, color: AppTokens.brand),
            const SizedBox(width: AppTokens.sp8),
            Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.textPrimary)),
          ]),
          const SizedBox(height: AppTokens.sp12),
          const Divider(height: 1),
          const SizedBox(height: AppTokens.sp12),
          child,
        ]),
      );
}

class _HighlightRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _HighlightRow(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: AppTokens.sm),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: AppTokens.sp12),
        Text(label,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color)),
      ]);
}

class _WhiteChip extends StatelessWidget {
  final String label;
  const _WhiteChip(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp10, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: AppTokens.chip,
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600)),
      );
}
