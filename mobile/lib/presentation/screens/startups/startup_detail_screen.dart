import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/repositories/investor_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

/// Full startup pitch & detail view shown to investors/stakeholders.
class StartupDetailScreen extends StatefulWidget {
  final String startupId;
  final StartupRepository? startupRepository;

  const StartupDetailScreen({
    super.key,
    required this.startupId,
    this.startupRepository,
  });

  @override
  State<StartupDetailScreen> createState() => _StartupDetailScreenState();
}

class _StartupDetailScreenState extends State<StartupDetailScreen> {
  late final StartupRepository _startupRepository;
  late final InvestorRepository _investorRepository;

  Map<String, dynamic>? _startup;
  bool _loading = true;
  String? _error;
  bool _saved = false;
  bool _savingWatchlist = false;

  @override
  void initState() {
    super.initState();
    _startupRepository =
        widget.startupRepository ?? StartupRepository.fromEnv();
    _investorRepository = InvestorRepository.fromEnv();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _startupRepository.getStartup(widget.startupId);
      if (!mounted) return;
      setState(() {
        _startup = result;
        _loading = false;
      });
      _loadWatchlist();
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load startup.';
        _loading = false;
      });
    }
  }

  /// Best-effort: non-investors may not have watchlist access (403) — in that
  /// case simply leave the button unsaved while still allowing taps to toggle.
  Future<void> _loadWatchlist() async {
    try {
      final list = await _investorRepository.getWatchlist();
      if (!mounted) return;
      final saved = list.any((item) =>
          item['startup_id']?.toString() == widget.startupId ||
          item['id']?.toString() == widget.startupId);
      setState(() => _saved = saved);
    } on DioException {
      // ignore — leave unsaved
    }
  }

  Future<void> _toggleWatchlist() async {
    final target = !_saved;
    setState(() {
      _saved = target;
      _savingWatchlist = true;
    });
    try {
      if (target) {
        await _investorRepository.addToWatchlist(widget.startupId);
      } else {
        await _investorRepository.removeFromWatchlist(widget.startupId);
      }
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() => _saved = !target);
      final response = error.response?.data;
      final message = response is Map && response['detail'] is String
          ? response['detail'] as String
          : 'Could not update watchlist.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _savingWatchlist = false);
    }
  }

  String _stageLabel(String? stage) => switch (stage) {
        'idea' => 'Ideation',
        'mvp' => 'MVP',
        'early' => 'Early Revenue',
        'growth' => 'Growth',
        'scale' => 'Scale',
        _ => '—',
      };

  double _readiness(String status) => switch (status) {
        'compliant' => 0.9,
        'in_review' => 0.6,
        'action_required' => 0.4,
        'pending' => 0.25,
        'non_compliant' => 0.15,
        _ => 0.25,
      };

  String _unitLabel(String? unit) => switch (unit) {
        'ugx' => 'UGX',
        'usd' => 'USD',
        'users' => 'Users',
        'customers' => 'Customers',
        'percent' => '%',
        'days' => 'Days',
        'other' => 'Other',
        _ => '',
      };

  String _groupLabel(String? group) => switch (group) {
        'investor' => 'Investors',
        'regulator' => 'Regulators',
        'customer' => 'Customers',
        'team' => 'Team',
        _ => 'Other',
      };

  String _numText(dynamic value) {
    if (value is num) {
      return value == value.roundToDouble()
          ? value.round().toString()
          : value.toString();
    }
    return value?.toString() ?? '';
  }

  String _moneyLabel(dynamic raiseAmount) {
    if (raiseAmount is num && raiseAmount > 0) {
      final digits = raiseAmount.round().toString();
      final buffer = StringBuffer();
      for (var i = 0; i < digits.length; i++) {
        if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
        buffer.write(digits[i]);
      }
      return '\$$buffer Seed Round';
    }
    return 'Not specified';
  }

  List<Map<String, dynamic>> _maps(dynamic raw) =>
      (raw as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;
    final hPad = wide ? AppTokens.sp32 : AppTokens.sp16;

    if (_loading) {
      return Scaffold(
        backgroundColor: AppTokens.canvas,
        appBar: AppBar(title: const Text('Startup')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _startup == null) {
      return Scaffold(
        backgroundColor: AppTokens.canvas,
        appBar: AppBar(title: const Text('Startup')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Unable to load startup.'),
              const SizedBox(height: AppTokens.sp8),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final data = _startup!;
    final name = data['name']?.toString() ?? 'Unnamed Startup';
    final tagline = data['tagline']?.toString() ?? '';
    final sector = data['sector']?.toString() ?? '';
    final stage = _stageLabel(data['stage']?.toString());
    final location = data['district']?.toString() ?? '';
    final founded = data['founded_year']?.toString() ?? '—';
    final teamSize = (data['team_size'] as num?)?.toInt() ?? 0;
    final complianceStatus =
        data['compliance_status']?.toString() ?? 'pending';
    final readiness = _readiness(complianceStatus);
    final description = data['description']?.toString() ?? '';
    final useOfFunds = data['use_of_funds']?.toString() ?? 'Not specified.';
    final fundingTarget = _moneyLabel(data['raise_amount_usd']);
    final logoUrl = data['logo_url']?.toString() ?? '';
    final desks = (data['assigned_desks'] as List<dynamic>? ?? const [])
        .map((desk) => desk.toString())
        .toList();

    final kpis = _maps(data['kpi_targets']).map((kpi) {
      final value = _numText(kpi['value']);
      final unit = _unitLabel(kpi['unit']?.toString());
      return (
        kpi['name']?.toString() ?? '',
        unit.isEmpty ? value : '$value $unit',
      );
    }).toList();

    final goals = _maps(data['goals'])
        .map((goal) => goal['title']?.toString() ?? '')
        .toList();

    final stakeholders = _maps(data['stakeholders']).map((stakeholder) {
      final role = stakeholder['role']?.toString() ?? '';
      final goal = stakeholder['engagement_goal']?.toString() ?? '';
      final label = role.isNotEmpty ? role : goal;
      return (
        _groupLabel(stakeholder['group']?.toString()),
        '${stakeholder['name'] ?? ''} — $label',
      );
    }).toList();

    final hasLogo = logoUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: Text(name),
        actions: [
          IconButton(
            tooltip: 'Save to watchlist',
            icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_outline),
            onPressed: _savingWatchlist ? null : _toggleWatchlist,
          ),
        ],
      ),
      body: ListView(
        padding:
            EdgeInsets.symmetric(horizontal: hPad, vertical: AppTokens.sp16),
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
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: AppTokens.sm,
                    image: hasLogo
                        ? DecorationImage(
                            image: NetworkImage(
                                ApiConstants.resolveMediaUrl(logoUrl)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: hasLogo
                      ? null
                      : const Icon(Icons.business,
                          color: Colors.white, size: 28),
                ),
                const SizedBox(width: AppTokens.sp16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                        Text(tagline,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                                height: 1.4)),
                      ]),
                ),
              ]),
              const SizedBox(height: AppTokens.sp14),
              Wrap(
                  spacing: AppTokens.sp8,
                  runSpacing: AppTokens.sp6,
                  children: [
                    _WhiteChip(sector),
                    _WhiteChip(stage),
                    _WhiteChip(location),
                    _WhiteChip('Founded $founded'),
                    _WhiteChip('Team: $teamSize'),
                  ]),
              const SizedBox(height: AppTokens.sp14),
              Row(children: [
                StatusBadge.fromStatus(complianceStatus),
                const SizedBox(width: AppTokens.sp12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Compliance: ${(readiness * 100).round()}%',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: readiness,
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
            child: Text(description,
                style: const TextStyle(
                    fontSize: 14, color: AppTokens.textPrimary, height: 1.6)),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── Funding ask ──────────────────────────────────────────────
          _Section(
            title: 'Funding Ask',
            icon: Icons.attach_money,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _HighlightRow(Icons.flag, fundingTarget, AppTokens.brand),
              const SizedBox(height: AppTokens.sp10),
              Text(useOfFunds,
                  style: const TextStyle(
                      fontSize: 13, color: AppTokens.textSecond, height: 1.5)),
            ]),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── KPIs ─────────────────────────────────────────────────────
          _Section(
            title: 'Key Targets',
            icon: Icons.flag_outlined,
            child: Column(
              children: kpis
                  .map((k) => Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
                        child: Row(children: [
                          Container(
                            width: 36,
                            height: 36,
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
              children: goals
                  .map((g) => Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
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
              children: desks
                  .map((d) => ActionChip(
                        label: Text(d),
                        avatar: const Icon(Icons.shield, size: 14),
                        onPressed: () => context.go(
                            '/compliance/desk/$d?startupId=${widget.startupId}'),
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
              children: stakeholders
                  .map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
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
                context.go('/startups/${widget.startupId}/connect'),
            icon: const Icon(Icons.send_outlined),
            label: const Text('Connect with this Startup'),
          ),
          const SizedBox(height: AppTokens.sp12),
          OutlinedButton.icon(
            onPressed: _savingWatchlist ? null : _toggleWatchlist,
            icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_outline),
            label: const Text('Save to Watchlist'),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
  }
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1), borderRadius: AppTokens.sm),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: AppTokens.sp12),
        Text(label,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: color)),
      ]);
}

class _WhiteChip extends StatelessWidget {
  final String label;
  const _WhiteChip(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: AppTokens.sp10, vertical: 3),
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
