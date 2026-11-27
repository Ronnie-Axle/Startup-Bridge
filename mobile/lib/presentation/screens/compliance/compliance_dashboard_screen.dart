import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

class ComplianceDashboardScreen extends StatefulWidget {
  final String startupId;
  final StartupRepository? startupRepository;

  const ComplianceDashboardScreen({
    super.key,
    required this.startupId,
    this.startupRepository,
  });

  @override
  State<ComplianceDashboardScreen> createState() =>
      _ComplianceDashboardScreenState();
}

class _ComplianceDashboardScreenState
    extends State<ComplianceDashboardScreen> {
  late final StartupRepository _startupRepository;
  Map<String, dynamic>? _compliance;
  TaskState _analysisState = TaskState.processing;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startupRepository =
        widget.startupRepository ?? StartupRepository.fromEnv();
    _loadCompliance();
  }

  Future<void> _loadCompliance() async {
    setState(() {
      _analysisState = TaskState.processing;
      _error = null;
    });
    try {
      final result =
          await _startupRepository.getComplianceStatus(widget.startupId);
      if (!mounted) return;
      setState(() {
        _compliance = result;
        _analysisState = TaskState.done;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load compliance status.';
        _analysisState = TaskState.failed;
      });
    }
  }

  Future<void> _rerunAnalysis() async {
    setState(() {
      _analysisState = TaskState.processing;
      _error = null;
    });
    try {
      await _startupRepository.analyzeStartup(widget.startupId);
      await _loadCompliance();
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to run compliance analysis.';
        _analysisState = TaskState.failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs    = theme.colorScheme;
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;
    final assignedDesks =
        (_compliance?['assigned_desks'] as List<dynamic>? ?? const [])
            .map((desk) => desk.toString())
            .toList();
    final analysisResult =
        _compliance?['ai_analysis_result'] as Map<String, dynamic>? ?? const {};
    final complianceGaps =
        (analysisResult['compliance_gaps'] as List<dynamic>? ?? const [])
            .map((gap) => gap.toString())
            .toList();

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
          if (_analysisState == TaskState.processing) ...[
            TaskStateBanner(
              state: _analysisState,
              detail: 'Startup: ${widget.startupId}',
            ),
            const SizedBox(height: AppTokens.sp16),
          ],
          if (_error != null) ...[
            TaskStateBanner(
              state: TaskState.failed,
              detail: _error!,
              onRetry: _loadCompliance,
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
                      StatusBadge.fromStatus(
                        _compliance?['compliance_status']?.toString() ??
                            'pending',
                      ),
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
                  Text(
                    '${assignedDesks.length} assigned regulatory desk${assignedDesks.length == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 13),
                  ),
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

          if (assignedDesks.isEmpty && _analysisState == TaskState.done)
            const Text('No regulatory desks have been assigned yet.')
          else
            ...assignedDesks.map(
              (desk) => Card(
                margin: const EdgeInsets.only(bottom: AppTokens.sp12),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.account_balance_outlined),
                  ),
                  title: Text(desk),
                  subtitle: Text(
                    _compliance?['compliance_status']?.toString() ??
                        'pending',
                  ),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => context.go(
                    '/compliance/desk/$desk?startupId=${widget.startupId}',
                  ),
                ),
              ),
            ),
          if (complianceGaps.isNotEmpty) ...[
            const SizedBox(height: AppTokens.sp12),
            Text(
              'Compliance gaps',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppTokens.sp8),
            ...complianceGaps.map(
              (gap) => ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text(gap),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
