import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';

class ComplianceDashboardScreen extends StatefulWidget {
  final String startupId;
  const ComplianceDashboardScreen({super.key, required this.startupId});

  @override
  State<ComplianceDashboardScreen> createState() =>
      _ComplianceDashboardScreenState();
}

class _ComplianceDashboardScreenState
    extends State<ComplianceDashboardScreen> {
  TaskState _analysisState = TaskState.done;

  void _rerunAnalysis() {
    setState(() => _analysisState = TaskState.processing);
    // TODO: call API → Celery task; simulate completion after 3 s for demo
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _analysisState = TaskState.done);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs    = theme.colorScheme;
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Compliance Status'),
        actions: [
          IconButton(
            tooltip: 'Re-run AI Analysis',
            icon: const Icon(Icons.autorenew),
            onPressed: _analysisState == TaskState.processing
                ? null
                : _rerunAnalysis,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
          vertical: AppTokens.sp16,
        ),
        children: [
          // ── AI analysis job state ──────────────────────────────────────
          if (_analysisState != TaskState.done) ...[
            TaskStateBanner(
              state: _analysisState,
              detail: 'Startup: ${widget.startupId}',
              onRetry: _analysisState == TaskState.failed ? _rerunAnalysis : null,
            ),
            const SizedBox(height: AppTokens.sp16),
          ],

          // ── Overall compliance card ────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Overall Compliance',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: AppTokens.sp12),
                  Row(
                    children: [
                      StatusBadge.inReview(),
                      const Spacer(),
                      FilledButton.tonalIcon(
                        onPressed: _analysisState == TaskState.processing
                            ? null
                            : _rerunAnalysis,
                        icon: const Icon(Icons.autorenew, size: 16),
                        label: const Text('Re-run Analysis'),
                        style: FilledButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.sp12,
                              vertical: AppTokens.sp8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sp12),
                  _SummaryRow(
                      icon: Icons.check_circle, color: Colors.green, label: '1 desk cleared'),
                  const SizedBox(height: AppTokens.sp4),
                  _SummaryRow(
                      icon: Icons.hourglass_top, color: Colors.orange, label: '2 desks in review'),
                  const SizedBox(height: AppTokens.sp4),
                  _SummaryRow(
                      icon: Icons.warning_amber_rounded, color: Colors.red, label: '1 action required'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp24),

          // ── Assigned desk cards ────────────────────────────────────────
          Text('Assigned Regulatory Desks',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppTokens.sp12),

          ..._deskItems.map((d) => _DeskComplianceCard(
                item: d,
                startupId: widget.startupId,
                onUpload: () => context.go(
                    '/docs/upload/${widget.startupId}'),
              )),
        ],
      ),
    );
  }
}

// ── Desk compliance card ──────────────────────────────────────────────────────

class _DeskItem {
  final String code;
  final String name;
  final IconData icon;
  final String status;
  final List<String> required;
  final List<String> submitted;
  const _DeskItem(this.code, this.name, this.icon, this.status,
      this.required, this.submitted);
}

const _deskItems = [
  _DeskItem(
    'URSB', 'Uganda Registration Services Bureau', Icons.business,
    'compliant',
    ['Certificate of Incorporation', 'Memorandum of Association'],
    ['Certificate of Incorporation', 'Memorandum of Association'],
  ),
  _DeskItem(
    'URA', 'Uganda Revenue Authority', Icons.receipt_long,
    'in_review',
    ['TIN Registration', 'Tax Clearance Certificate'],
    ['TIN Registration'],
  ),
  _DeskItem(
    'NEMA', 'Nat. Environment Management Authority', Icons.eco,
    'action_required',
    ['Environmental Impact Assessment', 'Waste Management Plan'],
    [],
  ),
];

class _DeskComplianceCard extends StatelessWidget {
  final _DeskItem item;
  final String startupId;
  final VoidCallback onUpload;

  const _DeskComplianceCard({
    required this.item,
    required this.startupId,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final submittedSet = item.submitted.toSet();

    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.sp12),
      child: InkWell(
        borderRadius: AppTokens.card,
        onTap: () => context.go(
            '/compliance/desk/${item.code}?startupId=$startupId'),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.sp16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────────
              Row(children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: cs.secondaryContainer,
                  child: Icon(item.icon,
                      color: cs.onSecondaryContainer, size: 18),
                ),
                const SizedBox(width: AppTokens.sp12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.code,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(item.name,
                          style: const TextStyle(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                StatusBadge.fromStatus(item.status),
              ]),

              const SizedBox(height: AppTokens.sp12),
              const Divider(height: 1),
              const SizedBox(height: AppTokens.sp12),

              // ── Required document checklist ───────────────────
              Text('Required documents',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant)),
              const SizedBox(height: AppTokens.sp8),
              ...item.required.map((doc) {
                final done = submittedSet.contains(doc);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.sp4),
                  child: Row(children: [
                    Icon(
                      done ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: done ? AppTokens.statusCompliant : cs.outline,
                    ),
                    const SizedBox(width: AppTokens.sp8),
                    Expanded(
                      child: Text(doc,
                          style: TextStyle(
                            fontSize: 13,
                            color: done
                                ? cs.onSurface
                                : cs.onSurface.withValues(alpha: 0.6),
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                          )),
                    ),
                  ]),
                );
              }),

              // ── Action row ────────────────────────────────────
              if (item.status != 'compliant') ...[
                const SizedBox(height: AppTokens.sp12),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: onUpload,
                    icon: const Icon(Icons.upload_file, size: 16),
                    label: const Text('Upload Doc'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.sp12, vertical: AppTokens.sp8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: AppTokens.sp8),
                  TextButton.icon(
                    onPressed: () => context.go(
                        '/compliance/desk/${item.code}?startupId=$startupId'),
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: const Text('View details'),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.sp8, vertical: AppTokens.sp8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  const _SummaryRow({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: AppTokens.sp8),
        Text(label, style: const TextStyle(fontSize: 13)),
      ]);
}
