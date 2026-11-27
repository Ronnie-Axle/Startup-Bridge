import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';

class InvestorMatchingScreen extends StatefulWidget {
  final String startupId;
  const InvestorMatchingScreen({super.key, required this.startupId});

  @override
  State<InvestorMatchingScreen> createState() => _InvestorMatchingScreenState();
}

class _InvestorMatchingScreenState extends State<InvestorMatchingScreen> {
  String? _stageFilter;
  String? _sectorFilter;
  TaskState _matchState = TaskState.done;

  static final _investors = [
    _Investor('i1', 'Catalyst Fund', 'Fintech, AgriTech', 'early', 50000, 500000, 0.91,
        'Strong fintech focus aligns with your mobile money product. '
            'Ticket size matches your seed round target.'),
    _Investor('i2', 'AfriInvest Capital', 'Fintech, HealthTech, EdTech', 'growth', 500000, 5000000, 0.78,
        'Portfolio focuses on later-stage companies; your early traction may qualify '
            'for their accelerator programme.'),
    _Investor('i3', 'Seedstars Uganda', 'General (all sectors)', 'mvp', 25000, 200000,  0.74,
        'Pan-African seed fund with strong local presence. Stage and ticket fit is excellent.'),
    _Investor('i4', 'Novastar Ventures', 'AgriTech, CleanTech', 'early', 100000, 1000000, 0.55,
        'Sector focus is adjacent; investor may consider fintech with rural finance angle.'),
  ];

  List<_Investor> get _filtered => _investors.where((inv) {
        final stageOk  = _stageFilter == null || inv.stage == _stageFilter;
        final sectorOk = _sectorFilter == null ||
            inv.sectors.toLowerCase().contains(_sectorFilter!.toLowerCase());
        return stageOk && sectorOk;
      }).toList()
        ..sort((a, b) => b.score.compareTo(a.score));

  void _refresh() {
    setState(() => _matchState = TaskState.processing);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _matchState = TaskState.done);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs    = theme.colorScheme;
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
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
                Text('Filter:',
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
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
                detail: 'Running AI investor matching…',
                onRetry: _matchState == TaskState.failed ? _refresh : null,
              ),
            ),

          // ── Match list ───────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
                vertical: AppTokens.sp8,
              ),
              itemCount: _filtered.length,
              itemBuilder: (_, i) => _InvestorCard(investor: _filtered[i]),
            ),
          ),
        ],
      ),
    );
  }
}

const _stages  = ['idea', 'mvp', 'early', 'growth', 'scale'];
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
  const _Investor(this.id, this.name, this.sectors, this.stage,
      this.minTicketUsd, this.maxTicketUsd, this.score, this.rationale);
}

class _InvestorCard extends StatelessWidget {
  final _Investor investor;
  const _InvestorCard({required this.investor});

  Color _scoreColor(double s) {
    if (s >= 0.8) return AppTokens.statusCompliant;
    if (s >= 0.6) return AppTokens.statusInReview;
    return AppTokens.jobQueued;
  }

  String _fmtTicket(int min, int max) =>
      '\$${_abbrev(min)} – \$${_abbrev(max)}';

  String _abbrev(int n) => n >= 1000000
      ? '${(n / 1000000).toStringAsFixed(1)}M'
      : n >= 1000
          ? '${(n / 1000).toStringAsFixed(0)}K'
          : '$n';

  @override
  Widget build(BuildContext context) {
    final cs    = Theme.of(context).colorScheme;
    final color = _scoreColor(investor.score);
    final pct   = (investor.score * 100).round();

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
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  Text(investor.sectors,
                      style: TextStyle(
                          fontSize: 12, color: cs.onSurfaceVariant),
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
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
          const SizedBox(height: AppTokens.sp12),

          // ── CTA row ───────────────────────────────────────────
          Row(children: [
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.send, size: 16),
              label: const Text('Express Interest'),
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
