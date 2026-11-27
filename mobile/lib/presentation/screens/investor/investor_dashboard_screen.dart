import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';

// ── Demo data ─────────────────────────────────────────────────────────────────

class _StartupListing {
  final String id;
  final String name;
  final String tagline;
  final String sector;
  final String stage;
  final String complianceStatus;
  final double readiness; // 0–1
  final String fundingTarget;
  final List<String> highlights;
  bool saved;

  _StartupListing({
    required this.id,
    required this.name,
    required this.tagline,
    required this.sector,
    required this.stage,
    required this.complianceStatus,
    required this.readiness,
    required this.fundingTarget,
    required this.highlights,
    this.saved = false,
  });
}

final _listings = [
  _StartupListing(
    id: 'startup-1',
    name: 'Kampala FinTech Ltd',
    tagline: 'Mobile-first finance for unbanked Ugandans via USSD & mobile money.',
    sector: 'Fintech',
    stage: 'MVP',
    complianceStatus: 'in_review',
    readiness: 0.68,
    fundingTarget: '\$500K Seed',
    highlights: ['10K target users', 'URSB registered', 'BOU licence pending'],
  ),
  _StartupListing(
    id: 'startup-2',
    name: 'AgroConnect Uganda',
    tagline: 'Last-mile agri-input distribution connecting 50,000 smallholder farmers.',
    sector: 'AgriTech',
    stage: 'Early Revenue',
    complianceStatus: 'compliant',
    readiness: 0.91,
    fundingTarget: '\$1.2M Series A',
    highlights: ['UGX 180M revenue', 'NEMA certified', '3 district pilots'],
  ),
  _StartupListing(
    id: 'startup-3',
    name: 'HealthLink Africa',
    tagline: 'Telemedicine & diagnostic AI for rural clinics across East Africa.',
    sector: 'HealthTech',
    stage: 'MVP',
    complianceStatus: 'action_required',
    readiness: 0.52,
    fundingTarget: '\$300K Pre-Seed',
    highlights: ['12 clinic pilots', 'MOH partnership', 'AI triage tool'],
  ),
  _StartupListing(
    id: 'startup-4',
    name: 'SolarGrid Kampala',
    tagline: 'Pay-as-you-go solar micro-grids for peri-urban households.',
    sector: 'CleanTech',
    stage: 'Growth',
    complianceStatus: 'compliant',
    readiness: 0.85,
    fundingTarget: '\$2M Series A',
    highlights: ['2,400 customers', 'ERA licensed', 'Carbon credits pipeline'],
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class InvestorDashboardScreen extends StatefulWidget {
  const InvestorDashboardScreen({super.key});

  @override
  State<InvestorDashboardScreen> createState() =>
      _InvestorDashboardScreenState();
}

class _InvestorDashboardScreenState extends State<InvestorDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);
  String? _sectorFilter;
  String? _stageFilter;

  List<_StartupListing> get _filtered => _listings.where((s) {
        final sec = _sectorFilter == null || s.sector == _sectorFilter;
        final stg = _stageFilter == null || s.stage == _stageFilter;
        return sec && stg;
      }).toList();

  List<_StartupListing> get _saved =>
      _listings.where((s) => s.saved).toList();

  void _toggleSave(_StartupListing l) =>
      setState(() => l.saved = !l.saved);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Investor Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Switch role',
            icon: const Icon(Icons.swap_horiz_outlined),
            onPressed: () => context.go('/role-select'),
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
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppTokens.brand,
          labelColor: AppTokens.brand,
          unselectedLabelColor: AppTokens.textSecond,
          tabs: const [
            Tab(text: 'Discover'),
            Tab(text: 'Watchlist'),
            Tab(text: 'Connections'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _DiscoverTab(
            listings: _filtered,
            sectorFilter: _sectorFilter,
            stageFilter: _stageFilter,
            onSectorChanged: (v) => setState(() => _sectorFilter = v),
            onStageChanged: (v) => setState(() => _stageFilter = v),
            onSave: _toggleSave,
          ),
          _WatchlistTab(saved: _saved, onSave: _toggleSave),
          const _ConnectionsTab(),
        ],
      ),
    );
  }
}

// ── Tab 1: Discover ───────────────────────────────────────────────────────────

class _DiscoverTab extends StatelessWidget {
  final List<_StartupListing> listings;
  final String? sectorFilter;
  final String? stageFilter;
  final ValueChanged<String?> onSectorChanged;
  final ValueChanged<String?> onStageChanged;
  final void Function(_StartupListing) onSave;

  const _DiscoverTab({
    required this.listings,
    required this.sectorFilter,
    required this.stageFilter,
    required this.onSectorChanged,
    required this.onStageChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;
    final hPad = wide ? AppTokens.sp32 : AppTokens.sp16;

    return Column(
      children: [
        // ── Summary strip ────────────────────────────────────────────
        Container(
          color: AppTokens.brand,
          padding: EdgeInsets.symmetric(
              horizontal: hPad, vertical: AppTokens.sp16),
          child: Row(children: [
            _SumStat('${_listings.length}', 'Active\nStartups'),
            _divider(),
            _SumStat(
                '${_listings.where((s) => s.saved).length}', 'Saved'),
            _divider(),
            _SumStat('2', 'Open\nRequests'),
          ]),
        ),

        // ── Filter chips ─────────────────────────────────────────────
        Container(
          color: AppTokens.surface,
          padding: EdgeInsets.symmetric(
              horizontal: hPad, vertical: AppTokens.sp10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              const Text('Sector:',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.textSecond)),
              const SizedBox(width: AppTokens.sp8),
              ..._sectors.map((s) => Padding(
                    padding: const EdgeInsets.only(right: AppTokens.sp6),
                    child: FilterChip(
                      label: Text(s),
                      selected: sectorFilter == s,
                      onSelected: (v) =>
                          onSectorChanged(v ? s : null),
                    ),
                  )),
              const SizedBox(width: AppTokens.sp12),
              const Text('Stage:',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.textSecond)),
              const SizedBox(width: AppTokens.sp8),
              ..._stages.map((s) => Padding(
                    padding: const EdgeInsets.only(right: AppTokens.sp6),
                    child: FilterChip(
                      label: Text(s),
                      selected: stageFilter == s,
                      onSelected: (v) =>
                          onStageChanged(v ? s : null),
                    ),
                  )),
            ]),
          ),
        ),
        const Divider(height: 1),

        // ── Startup cards ────────────────────────────────────────────
        Expanded(
          child: listings.isEmpty
              ? const Center(
                  child: Text('No startups match your filters.',
                      style: TextStyle(color: AppTokens.textSecond)))
              : ListView.builder(
                  padding: EdgeInsets.symmetric(
                      horizontal: hPad, vertical: AppTokens.sp16),
                  itemCount: listings.length,
                  itemBuilder: (_, i) => _StartupCard(
                    listing: listings[i],
                    onSave: () => onSave(listings[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

Widget _divider() => Container(
      width: 1,
      height: 36,
      color: Colors.white.withValues(alpha: 0.3),
      margin: const EdgeInsets.symmetric(horizontal: AppTokens.sp16),
    );

const _sectors = ['Fintech', 'AgriTech', 'HealthTech', 'CleanTech'];
const _stages  = ['MVP', 'Early Revenue', 'Growth', 'Scale'];

class _SumStat extends StatelessWidget {
  final String value;
  final String label;
  const _SumStat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.3)),
        ],
      );
}

// ── Startup discovery card ────────────────────────────────────────────────────

class _StartupCard extends StatelessWidget {
  final _StartupListing listing;
  final VoidCallback onSave;

  const _StartupCard({required this.listing, required this.onSave});

  Color _readinessColor(double v) {
    if (v >= 0.8) return AppTokens.statusGreen;
    if (v >= 0.55) return AppTokens.statusAmber;
    return AppTokens.statusRed;
  }

  @override
  Widget build(BuildContext context) {
    final rc = _readinessColor(listing.readiness);
    final pct = (listing.readiness * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.sp12),
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: AppTokens.card,
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Header ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.sp16, AppTokens.sp16, AppTokens.sp12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo placeholder
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppTokens.tintLight,
                  borderRadius: AppTokens.sm,
                ),
                child: const Icon(Icons.business,
                    size: 24, color: AppTokens.brand),
              ),
              const SizedBox(width: AppTokens.sp12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(listing.name,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTokens.textPrimary)),
                  const SizedBox(height: AppTokens.sp4),
                  Wrap(spacing: AppTokens.sp6, children: [
                    _Pill(listing.sector, AppTokens.brand),
                    _Pill(listing.stage, AppTokens.statusAmber),
                  ]),
                ]),
              ),
              // Save button
              IconButton(
                icon: Icon(
                  listing.saved ? Icons.bookmark : Icons.bookmark_outline,
                  color: listing.saved ? AppTokens.brand : AppTokens.textSecond,
                ),
                onPressed: onSave,
                tooltip: listing.saved ? 'Remove from watchlist' : 'Save',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),

        // ── Tagline ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.sp16, AppTokens.sp10, AppTokens.sp16, 0),
          child: Text(listing.tagline,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppTokens.textSecond,
                  height: 1.45)),
        ),

        // ── Highlights ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.sp16, AppTokens.sp10, AppTokens.sp16, 0),
          child: Wrap(
            spacing: AppTokens.sp6,
            runSpacing: AppTokens.sp4,
            children: listing.highlights
                .map((h) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.sp8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTokens.canvas,
                        borderRadius: AppTokens.chip,
                        border: Border.all(color: AppTokens.border),
                      ),
                      child: Text(h,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppTokens.textPrimary,
                              fontWeight: FontWeight.w500)),
                    ))
                .toList(),
          ),
        ),

        // ── Compliance readiness bar ───────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.sp16, AppTokens.sp12, AppTokens.sp16, 0),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                  Text('Compliance Readiness',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.textSecond)),
                  Text('$pct%',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: rc)),
                ]),
                const SizedBox(height: AppTokens.sp4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: listing.readiness,
                    minHeight: 5,
                    backgroundColor: AppTokens.border,
                    valueColor: AlwaysStoppedAnimation<Color>(rc),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: AppTokens.sp16),
            StatusBadge.fromStatus(listing.complianceStatus),
          ]),
        ),

        // ── CTA row ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.all(AppTokens.sp12),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    context.go('/startups/${listing.id}'),
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('View Details'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.sp8),
            OutlinedButton.icon(
              onPressed: () =>
                  context.go('/startups/${listing.id}/connect'),
              icon: const Icon(Icons.send_outlined, size: 16),
              label: const Text('Connect'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.sp12),
                textStyle: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ── Tab 2: Watchlist ──────────────────────────────────────────────────────────

class _WatchlistTab extends StatelessWidget {
  final List<_StartupListing> saved;
  final void Function(_StartupListing) onSave;

  const _WatchlistTab({required this.saved, required this.onSave});

  @override
  Widget build(BuildContext context) {
    if (saved.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.bookmark_outline, size: 48, color: AppTokens.textDisabled),
          SizedBox(height: AppTokens.sp12),
          Text('No startups saved yet.',
              style: TextStyle(color: AppTokens.textSecond, fontSize: 14)),
          SizedBox(height: AppTokens.sp4),
          Text('Tap the bookmark icon on any startup card.',
              style: TextStyle(color: AppTokens.textDisabled, fontSize: 12)),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppTokens.sp16),
      itemCount: saved.length,
      itemBuilder: (_, i) =>
          _StartupCard(listing: saved[i], onSave: () => onSave(saved[i])),
    );
  }
}

// ── Tab 3: Connections ────────────────────────────────────────────────────────

class _ConnectionsTab extends StatelessWidget {
  const _ConnectionsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: const [
        _ConnectionTile(
          startup: 'Kampala FinTech Ltd',
          type: 'Equity / Seed Investment',
          status: 'sent',
          date: '2026-11-25',
        ),
        _ConnectionTile(
          startup: 'AgroConnect Uganda',
          type: 'Strategic Partnership',
          status: 'connected',
          date: '2026-11-20',
        ),
        _ConnectionTile(
          startup: 'HealthLink Africa',
          type: 'Grant / Impact Funding',
          status: 'review',
          date: '2026-11-22',
        ),
      ],
    );
  }
}

class _ConnectionTile extends StatelessWidget {
  final String startup;
  final String type;
  final String status;
  final String date;

  const _ConnectionTile({
    required this.startup,
    required this.type,
    required this.status,
    required this.date,
  });

  StatusBadge _statusBadge() => switch (status) {
        'connected' => StatusBadge.compliant(),
        'review'    => StatusBadge.inReview(),
        _           => StatusBadge.pending(),
      };

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp10),
        padding: const EdgeInsets.all(AppTokens.sp16),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: const Icon(Icons.business, size: 20, color: AppTokens.brand),
          ),
          const SizedBox(width: AppTokens.sp12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(startup,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.textPrimary)),
              Text(type,
                  style: const TextStyle(
                      fontSize: 12, color: AppTokens.textSecond)),
              Text(date,
                  style: const TextStyle(
                      fontSize: 11, color: AppTokens.textDisabled)),
            ]),
          ),
          _statusBadge(),
        ]),
      );
}

// ── Shared micro-widgets ──────────────────────────────────────────────────────

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  const _Pill(this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: AppTokens.chip,
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w700)),
      );
}
