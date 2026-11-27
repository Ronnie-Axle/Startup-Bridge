import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

/// Pill-shaped semantic status chip.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bgColor,
    this.icon,
  });

  factory StatusBadge.compliant() => const StatusBadge(
        label: 'Compliant',
        color: AppTokens.statusGreen,
        bgColor: AppTokens.statusGreenBg,
        icon: Icons.check_circle_outline,
      );

  factory StatusBadge.inReview() => const StatusBadge(
        label: 'In Review',
        color: AppTokens.statusAmber,
        bgColor: AppTokens.statusAmberBg,
        icon: Icons.hourglass_top,
      );

  factory StatusBadge.pending() => const StatusBadge(
        label: 'Pending',
        color: AppTokens.statusBlue,
        bgColor: AppTokens.statusBlueBg,
        icon: Icons.schedule,
      );

  factory StatusBadge.actionRequired() => const StatusBadge(
        label: 'Action Required',
        color: AppTokens.statusRed,
        bgColor: AppTokens.statusRedBg,
        icon: Icons.warning_amber_rounded,
      );

  factory StatusBadge.nonCompliant() => const StatusBadge(
        label: 'Non-Compliant',
        color: AppTokens.statusRed,
        bgColor: AppTokens.statusRedBg,
        icon: Icons.cancel_outlined,
      );

  factory StatusBadge.fromStatus(String status) => switch (status) {
        'compliant'       => StatusBadge.compliant(),
        'in_review'       => StatusBadge.inReview(),
        'action_required' => StatusBadge.actionRequired(),
        'non_compliant'   => StatusBadge.nonCompliant(),
        _                 => StatusBadge.pending(),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp10, vertical: 3),
      decoration: BoxDecoration(color: bgColor, borderRadius: AppTokens.chip),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }
}
