import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/repositories/investor_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

// ── Local model ───────────────────────────────────────────────────────────────

class _StartupListing {
  final String id;
  final String name;
  final String tagline;
  final String sector;
  final String stage; // API value: idea, mvp, early, growth, scale
  final String complianceStatus;
  final double readiness; // 0–1
  final String fundingTarget;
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
    this.saved = false,
  });
}

double _readinessFor(String? status) => switch (status) {
      'compliant' => 0.9,
      'in_review' => 0.6,
      'action_required' => 0.4,
      'pending' => 0.25,
      'non_compliant' => 0.15,
      _ => 0.25,
    };

String _stageLabel(String stage) => switch (stage) {
      'idea' => 'Ideation',
      'mvp' => 'MVP',
      'early' => 'Early Revenue',
      'growth' => 'Growth',
      'scale' => 'Scale',
      _ => stage,
    };

String _fundingTarget(Object? raw) {
  final n = (raw as num?)?.toDouble();
  if (n == null || n <= 0) return '';
  if (n >= 1000000) return '\$${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '\$${(n / 1000).toStringAsFixed(0)}K';
  return '\$${n.toStringAsFixed(0)}';
}

_StartupListing _listingFromMap(Map<String, dynamic> m, {bool saved = false}) =>
    _StartupListing(
      id: m['id'] as String? ?? '',
      name: m['name'] as String? ?? 'Untitled startup',
      tagline: m['tagline'] as String? ?? '',
      sector: m['sector'] as String? ?? '',
      stage: m['stage'] as String? ?? '',
      complianceStatus: m['compliance_status'] as String? ?? 'pending',
      readiness: _readinessFor(m['compliance_status'] as String?),
      fundingTarget: _fundingTarget(m['raise_amount_usd']),
      saved: saved,
    );

String _interestLabel(String? type) => switch (type) {
      'equity' || 'invest' => 'Equity / Seed Investment',
      'grant' => 'Grant / Impact Funding',
      'partnership' => 'Strategic / Regulatory Partnership',
      'pilot' => 'Pilot / Customer',
      _ => type ?? '—',
    };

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
  late final StartupRepository _startupRepository;
  late final InvestorRepository _investorRepository;

  String? _sectorFilter;
  String? _stageFilter;

  bool _loading = true;
  String? _loadError;

  List<_StartupListing> _discover = [];
  List<_StartupListing> _watchlist = [];
  Set<String> _watchlistIds = {};
  List<Map<String, dynamic>> _connections = [];

  @override
  void initState() {
    super.initState();
    _startupRepository = StartupRepository.fromEnv();
    _investorRepository = InvestorRepository.fromEnv();
    _load();
  }

  List<_StartupListing> get _filtered => _discover.where((s) {
        final sec = _sectorFilter == null || s.sector == _sectorFilter;
        final stg = _stageFilter == null || s.stage == _stageFilter;
        return sec && stg;
      }).toList();

  int get _openRequests =>
      _connections.where((c) => (c['status'] as String?) == 'sent').length;

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
    }
    return 'Something went wrong. Please try again.';
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _syncSavedFlags() {
    for (final d in _discover) {
      d.saved = _watchlistIds.contains(d.id);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        _startupRepository.listStartups(),
        _investorRepository.getWatchlist(),
        _investorRepository.getConnections(),
      ]);
      if (!mounted) return;
      final startups = results[0];
      final watchlist = results[1];
      final connections = results[2];
      setState(() {
        _discover = startups.map((m) => _listingFromMap(m)).toList();
        _watchlist =
            watchlist.map((m) => _listingFromMap(m, saved: true)).toList();
        _watchlistIds = _watchlist.map((w) => w.id).toSet();
        _connections = connections;
        _syncSavedFlags();
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = _errorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _refreshWatchlist() async {
    try {
      final watchlist = await _investorRepository.getWatchlist();
      if (!mounted) return;
      setState(() {
        _watchlist =
            watchlist.map((m) => _listingFromMap(m, saved: true)).toList();
        _watchlistIds = _watchlist.map((w) => w.id).toSet();
        _syncSavedFlags();
      });
    } on DioException {
      // Non-fatal: keep the optimistic state already shown.
    }
  }

  Future<void> _toggleSave(_StartupListing l) async {
    final wasSaved = _watchlistIds.contains(l.id);
    setState(() {
      if (wasSaved) {
        _watchlistIds.remove(l.id);
        _watchlist.removeWhere((w) => w.id == l.id);
      } else {
        _watchlistIds.add(l.id);
      }
      _syncSavedFlags();
    });
    try {
      if (wasSaved) {
        await _investorRepository.removeFromWatchlist(l.id);
      } else {
        await _investorRepository.addToWatchlist(l.id);
      }
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasSaved) {
          _watchlistIds.add(l.id);
        } else {
          _watchlistIds.remove(l.id);
        }
        _syncSavedFlags();
      });
      _snack(_errorMessage(error));
      return;
    }
    if (!wasSaved) {
      await _refreshWatchlist();
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          indicatorColor: AppTokens.tintLight,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          tabs: const [
            Tab(text: 'Discover'),
            Tab(text: 'Watchlist'),
            Tab(text: 'Connections'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _ErrorRetry(message: _loadError!, onRetry: _load)
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _DiscoverTab(
                      listings: _filtered,
                      totalStartups: _discover.length,
                      savedCount: _watchlistIds.length,
                      openRequests: _openRequests,
                      sectorFilter: _sectorFilter,
                      stageFilter: _stageFilter,
                      onSectorChanged: (v) => setState(() => _sectorFilter = v),
                      onStageChanged: (v) => setState(() => _stageFilter = v),
                      onSave: _toggleSave,
                    ),
                    _WatchlistTab(saved: _watchlist, onSave: _toggleSave),
                    _ConnectionsTab(connections: _connections),
                  ],
                ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.sp24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off,
                size: 40, color: AppTokens.textDisabled),
            const SizedBox(height: AppTokens.sp12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppTokens.sp16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ]),
        ),
      );
}

// ── Tab 1: Discover ───────────────────────────────────────────────────────────

class _DiscoverTab extends StatelessWidget {
  final List<_StartupListing> listings;
  final int totalStartups;
  final int savedCount;
  final int openRequests;
  final String? sectorFilter;
  final String? stageFilter;
  final ValueChanged<String?> onSectorChanged;
  final ValueChanged<String?> onStageChanged;
  final void Function(_StartupListing) onSave;

  const _DiscoverTab({
    required this.listings,
    required this.totalStartups,
    required this.savedCount,
    required this.openRequests,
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
          padding:
              EdgeInsets.symmetric(horizontal: hPad, vertical: AppTokens.sp16),
          child: Row(children: [
            _SumStat('$totalStartups', 'Active\nStartups'),
            _divider(),
            _SumStat('$savedCount', 'Saved'),
            _divider(),
            _SumStat('$openRequests', 'Open\nRequests'),
          ]),
        ),

        // ── Filter chips ─────────────────────────────────────────────
        Container(
          color: AppTokens.surface,
          padding:
              EdgeInsets.symmetric(horizontal: hPad, vertical: AppTokens.sp10),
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
                      onSelected: (v) => onSectorChanged(v ? s : null),
                    ),
                  )),
              const SizedBox(width: AppTokens.sp12),
              const Text('Stage:',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.textSecond)),
              const SizedBox(width: AppTokens.sp8),
              ..._stageOptions.map((o) => Padding(
                    padding: const EdgeInsets.only(right: AppTokens.sp6),
                    child: FilterChip(
                      label: Text(o.$2),
                      selected: stageFilter == o.$1,
                      onSelected: (v) => onStageChanged(v ? o.$1 : null),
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
const List<(String, String)> _stageOptions = [
  ('idea', 'Ideation'),
  ('mvp', 'MVP'),
  ('early', 'Early Revenue'),
  ('growth', 'Growth'),
  ('scale', 'Scale'),
];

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
              style: const TextStyle(
                  fontSize: 11, color: Colors.white, height: 1.3)),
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
                width: 44,
                height: 44,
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
                        _Pill(
                            _stageLabel(listing.stage), AppTokens.statusAmber),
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
                  fontSize: 13, color: AppTokens.textSecond, height: 1.45)),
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
                          const Text('Compliance Readiness',
                              style: TextStyle(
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
                onPressed: () => context.go('/startups/${listing.id}'),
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
              onPressed: () => context.go('/startups/${listing.id}/connect'),
              icon: const Icon(Icons.send_outlined, size: 16),
              label: const Text('Connect'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.sp12),
                textStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
              style: TextStyle(color: AppTokens.textSecond, fontSize: 12)),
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
  final List<Map<String, dynamic>> connections;

  const _ConnectionsTab({required this.connections});

  @override
  Widget build(BuildContext context) {
    if (connections.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.send_outlined, size: 48, color: AppTokens.textDisabled),
          SizedBox(height: AppTokens.sp12),
          Text('No connection requests yet.',
              style: TextStyle(color: AppTokens.textSecond, fontSize: 14)),
          SizedBox(height: AppTokens.sp4),
          Text('Reach out to a startup from the Discover tab.',
              style: TextStyle(color: AppTokens.textSecond, fontSize: 12)),
        ]),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: connections.map((c) {
        final createdAt = c['created_at'] as String? ?? '';
        return _ConnectionTile(
          startup: c['startup_name'] as String? ?? 'Unknown startup',
          type: _interestLabel(c['interest_type'] as String?),
          status: c['status'] as String? ?? '',
          date: createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt,
        );
      }).toList(),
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
        'accepted' || 'connected' => StatusBadge.compliant(),
        'declined' => StatusBadge.actionRequired(),
        _ => StatusBadge.pending(),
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: const Icon(Icons.business, size: 20, color: AppTokens.brand),
          ),
          const SizedBox(width: AppTokens.sp12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                      fontSize: 11, color: AppTokens.textSecond)),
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
        padding:
            const EdgeInsets.symmetric(horizontal: AppTokens.sp8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: AppTokens.chip,
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w700)),
      );
}
