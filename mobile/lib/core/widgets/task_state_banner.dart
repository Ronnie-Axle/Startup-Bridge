import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

/// Represents the lifecycle state of an async background job
/// (Celery task: document analysis, compliance check, investor match).
enum TaskState { queued, processing, done, failed }

extension TaskStateX on TaskState {
  String get label => switch (this) {
        TaskState.queued     => 'Queued — waiting for worker',
        TaskState.processing => 'AI is analysing your document…',
        TaskState.done       => 'Analysis complete',
        TaskState.failed     => 'Analysis failed',
      };

  Color get color => switch (this) {
        TaskState.queued     => AppTokens.jobQueued,
        TaskState.processing => AppTokens.jobProcessing,
        TaskState.done       => AppTokens.jobDone,
        TaskState.failed     => AppTokens.jobFailed,
      };

  IconData get icon => switch (this) {
        TaskState.queued     => Icons.schedule,
        TaskState.processing => Icons.autorenew,
        TaskState.done       => Icons.check_circle,
        TaskState.failed     => Icons.error_outline,
      };
}

/// Shows the current Celery job state with optional retry action.
/// Drops into any screen that deals with async operations.
class TaskStateBanner extends StatelessWidget {
  final TaskState state;
  final String? detail;         // extra context, e.g. document file name
  final VoidCallback? onRetry;  // shown only when state == failed

  const TaskStateBanner({
    super.key,
    required this.state,
    this.detail,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final color = state.color;
    final spinning = state == TaskState.processing;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.sp16,
        vertical: AppTokens.sp12,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppTokens.card,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          // ── Icon (spinning if processing) ─────────────────────
          spinning
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              : Icon(state.icon, color: color, size: 20),
          const SizedBox(width: AppTokens.sp12),

          // ── Label + optional detail ───────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: TextStyle(
                      color: color.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Retry button ───────────────────────────────────────
          if (state == TaskState.failed && onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(
                foregroundColor: color,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.sp8,
                  vertical: AppTokens.sp4,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }
}
