import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';
import 'package:startup_bridge/data/repositories/investor_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

class InvestorMatchingScreen extends StatefulWidget {
  final String startupId;
  final InvestorRepository? investorRepository;

  const InvestorMatchingScreen({
    super.key,
    required this.startupId,
    this.investorRepository,
  });

  @override
  State<InvestorMatchingScreen> createState() => _InvestorMatchingScreenState();
}

class _InvestorMatchingScreenState extends State<InvestorMatchingScreen> {
  String? _stageFilter;
  String? _sectorFilter;
  late final InvestorRepository _investorRepository;
  List<_Investor> _investors = [];
  TaskState _matchState = TaskState.processing;
  String? _error;
  String? _startupId;

  String get _id => _startupId ?? widget.startupId;

  @override
  void initState() {
    super.initState();
    _investorRepository =
        widget.investorRepository ?? InvestorRepository.fromEnv();
    _refresh();
  }

  List<_Investor> get _filtered => _investors.where((inv) {
        final stageOk = _stageFilter == null || inv.stage == _stageFilter;
        final sectorOk = _sectorFilter == null ||
            inv.sectors.toLowerCase().contains(_sectorFilter!.toLowerCase());
        return stageOk && sectorOk;
      }).toList()
        ..sort((a, b) => b.score.compareTo(a.score));

  Future<void> _refresh() async {
    setState(() {
      _matchState = TaskState.processing;
      _error = null;
    });
    try {
      _startupId ??= await StartupRepository.resolveCurrentId(widget.startupId);
      final matches = await _investorRepository.getMatches(_id);
      if (!mounted) return;
      setState(() {
        _investors = matches.map(_Investor.fromJson).toList();
        _matchState = TaskState.done;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load investor matches.';
        _matchState = TaskState.failed;
      });
    }
  }

  Future<void> _expressInterest(_Investor investor) async {
    try {
      await _investorRepository.updateMatchStatus(investor.id, 'contacted');
      if (!mounted) return;
      setState(() => investor.status = 'contacted');
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      final message = response is Map && response['detail'] is String
          ? response['detail'] as String
          : 'Unable to update this match.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Investor Matching'),
        actions: [
          IconButton(
            tooltip: 'Refresh matches',
            icon: const Icon(Icons.autorenew),
            onPressed: _matchState == TaskState.processing ? null : _refresh,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Filter bar ───────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
              vertical: AppTokens.sp12,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text('Filter:',
                    style:
                        TextStyle(fontSize: 13, color: AppTokens.textSecond)),
                const SizedBox(width: AppTokens.sp8),
                ..._stages.map((s) => Padding(
                      padding: const EdgeInsets.only(right: AppTokens.sp8),
                      child: FilterChip(
                        label: Text(s),
                        selected: _stageFilter == s,
                        onSelected: (v) =>
                            setState(() => _stageFilter = v ? s : null),
                      ),
                    )),
                const SizedBox(width: AppTokens.sp8),
                ..._sectors.map((s) => Padding(
                      padding: const EdgeInsets.only(right: AppTokens.sp8),
                      child: FilterChip(
                        label: Text(s),
                        selected: _sectorFilter == s,
                        onSelected: (v) =>
                            setState(() => _sectorFilter = v ? s : null),
                      ),
                    )),
              ]),
            ),
          ),

          // ── Job state banner ─────────────────────────────────────────
          if (_matchState != TaskState.done)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
              ),
              child: TaskStateBanner(
                state: _matchState,
                detail: _error ?? 'Loading saved investor matches…',
                onRetry: _matchState == TaskState.failed ? _refresh : null,
              ),
            ),

          // ── Match list ───────────────────────────────────────────────
          Expanded(
            child: _matchState == TaskState.failed
                ? Center(
                    child: Text(_error ?? 'Unable to load investor matches.'))
                : _filtered.isEmpty && _matchState == TaskState.done
                    ? const Center(
                        child: Text('No investor matches are available yet.'),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
                          vertical: AppTokens.sp8,
                        ),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => _InvestorCard(
                          investor: _filtered[i],
                          onExpressInterest: () =>
                              _expressInterest(_filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

const _stages = ['idea', 'mvp', 'early', 'growth', 'scale'];
const _sectors = ['Fintech', 'AgriTech', 'HealthTech', 'CleanTech'];

class _Investor {
  final String id;
  final String name;
  final String sectors;
  final String stage;
  final int minTicketUsd;
  final int maxTicketUsd;
  final double score;
  final String rationale;
  String status;
  _Investor(this.id, this.name, this.sectors, this.stage, this.minTicketUsd,
      this.maxTicketUsd, this.score, this.rationale,
      {this.status = 'suggested'});

  factory _Investor.fromJson(Map<String, dynamic> json) {
    final focus = (json['investment_focus'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList();
    final stages = (json['preferred_stages'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList();
    return _Investor(
      json['id'] as String,
      json['investor_name'] as String? ?? json['investor_id'] as String,
      focus.isEmpty ? 'General' : focus.join(', '),
      stages.isEmpty ? 'all stages' : stages.first,
      json['ticket_size_min_usd'] as int? ?? 0,
      json['ticket_size_max_usd'] as int? ?? 0,
      (json['match_score'] as num?)?.toDouble() ?? 0,
      json['rationale'] as String? ?? '',
      status: json['status'] as String? ?? 'suggested',
    );
  }
}

class _InvestorCard extends StatelessWidget {
  final _Investor investor;
  final VoidCallback onExpressInterest;
  const _InvestorCard({
    required this.investor,
    required this.onExpressInterest,
  });

  Color _scoreColor(double s) {
    if (s >= 0.8) return AppTokens.statusCompliant;
    if (s >= 0.6) return AppTokens.statusInReview;
    return AppTokens.jobQueued;
  }

  String _fmtTicket(int min, int max) => min == 0 && max == 0
      ? 'Flexible ticket'
      : '\$${_abbrev(min)} – \$${_abbrev(max)}';

  String _abbrev(int n) => n >= 1000000
      ? '${(n / 1000000).toStringAsFixed(1)}M'
      : n >= 1000
          ? '${(n / 1000).toStringAsFixed(0)}K'
          : '$n';

  @override
  Widget build(BuildContext context) {
    final color = _scoreColor(investor.score);
    final pct = (investor.score * 100).round();

    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.sp12),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.sp16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Header ───────────────────────────────────────────────
          Row(children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(Icons.business_center, color: color),
            ),
            const SizedBox(width: AppTokens.sp12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(investor.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTokens.textPrimary)),
                  Text(investor.sectors,
                      style: const TextStyle(
                          fontSize: 12, color: AppTokens.textSecond),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            // ── Score ring ──────────────────────────────────────
            SizedBox.square(
              dimension: 52,
              child: Stack(alignment: Alignment.center, children: [
                CircularProgressIndicator(
                  value: investor.score,
                  strokeWidth: 5,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
                Text('$pct%',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ]),
            ),
          ]),
          const SizedBox(height: AppTokens.sp12),

          // ── Chips ─────────────────────────────────────────────
          Wrap(spacing: AppTokens.sp8, runSpacing: AppTokens.sp4, children: [
            _Chip(Icons.stairs, investor.stage.toUpperCase()),
            _Chip(Icons.attach_money,
                _fmtTicket(investor.minTicketUsd, investor.maxTicketUsd)),
          ]),
          const SizedBox(height: AppTokens.sp12),

          // ── Rationale ─────────────────────────────────────────
          Text(investor.rationale,
              style:
                  const TextStyle(fontSize: 13, color: AppTokens.textSecond)),
          const SizedBox(height: AppTokens.sp12),

          // ── CTA row ───────────────────────────────────────────
          Row(children: [
            OutlinedButton.icon(
              onPressed:
                  investor.status == 'contacted' ? null : onExpressInterest,
              icon: const Icon(Icons.send, size: 16),
              label: Text(
                investor.status == 'contacted'
                    ? 'Interest sent'
                    : 'Express Interest',
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.sp12, vertical: AppTokens.sp8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: AppTokens.sp8),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.sp8, vertical: AppTokens.sp8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('View Profile'),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Chip(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp8, vertical: AppTokens.sp4),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: AppTokens.chip,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: cs.onSecondaryContainer),
        const SizedBox(width: AppTokens.sp4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: cs.onSecondaryContainer,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
