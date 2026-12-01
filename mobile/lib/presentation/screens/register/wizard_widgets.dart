import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

// ── Step indicator ─────────────────────────────────────────────────────────────

class WizardStepIndicator extends StatelessWidget {
  final int currentStep; // 0-based
  final int totalSteps;
  final List<String> labels;

  const WizardStepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp16, vertical: AppTokens.sp20),
      child: Row(
        children: List.generate(totalSteps * 2 - 1, (i) {
          if (i.isOdd) {
            // Connector line
            final filled = i ~/ 2 < currentStep;
            return Expanded(
              child: Container(
                height: 2,
                color: filled ? AppTokens.brand : AppTokens.border,
              ),
            );
          }
          final step = i ~/ 2;
          final done = step < currentStep;
          final active = step == currentStep;
          final stepColor =
              (done || active) ? AppTokens.brand : AppTokens.border;
          final textColor =
              (done || active) ? Colors.white : AppTokens.textDisabled;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: stepColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: stepColor),
                ),
                child: Center(
                  child: done
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : Text(
                          '${step + 1}',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textColor),
                        ),
                ),
              ),
              const SizedBox(height: AppTokens.sp4),
              Text(
                labels[step],
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppTokens.brand : AppTokens.textSecond),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ── Progress bar sub-title ────────────────────────────────────────────────────

class WizardProgress extends StatelessWidget {
  final int current;
  final int total;
  const WizardProgress({super.key, required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: (current + 1) / total,
      backgroundColor: AppTokens.border,
      valueColor: const AlwaysStoppedAnimation<Color>(AppTokens.brand),
      minHeight: 3,
    );
  }
}

// ── Section card header ──────────────────────────────────────────────────────

class WizardSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<Widget> children;

  const WizardSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: AppTokens.card,
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section header ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.sp16, vertical: 14),
            decoration: const BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: const BorderRadius.only(
                topLeft: const Radius.circular(AppTokens.r16),
                topRight: const Radius.circular(AppTokens.r16),
              ),
            ),
            child: Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTokens.brand,
                  borderRadius: AppTokens.sm,
                ),
                child: Icon(icon, size: 17, color: Colors.white),
              ),
              const SizedBox(width: AppTokens.sp12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.textPrimary)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 12, color: AppTokens.textSecond)),
                  ],
                ),
              ),
            ]),
          ),
          // ── Content ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(AppTokens.sp16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children),
          ),
        ],
      ),
    );
  }
}

// ── Form field wrapper ────────────────────────────────────────────────────────

class WizardField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffix;

  const WizardField({
    super.key,
    required this.label,
    this.hint,
    required this.controller,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.sp12),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            suffixIcon: suffix,
          ),
        ),
      );
}

// ── Navigator buttons ─────────────────────────────────────────────────────────

class WizardNavBar extends StatelessWidget {
  final int step;
  final int total;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final bool nextEnabled;
  final bool isLoading;
  final String? nextLabel;

  const WizardNavBar({
    super.key,
    required this.step,
    required this.total,
    this.onBack,
    required this.onNext,
    this.nextEnabled = true,
    this.isLoading = false,
    this.nextLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isLast = step == total - 1;
    final label =
        nextLabel ?? (isLast ? 'Complete Registration' : 'Save & Continue');

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.sp16, AppTokens.sp12, AppTokens.sp16, AppTokens.sp20),
      decoration: const BoxDecoration(
        color: AppTokens.surface,
        border: Border(top: BorderSide(color: AppTokens.border)),
      ),
      child: Row(children: [
        if (step > 0)
          OutlinedButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(100, 48),
            ),
          ),
        if (step > 0) const SizedBox(width: AppTokens.sp12),
        Expanded(
          child: FilledButton(
            onPressed: nextEnabled && !isLoading ? onNext : null,
            child: isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(label),
                      const SizedBox(width: AppTokens.sp8),
                      Icon(
                          isLast
                              ? Icons.check_circle_outline
                              : Icons.arrow_forward,
                          size: 18),
                    ],
                  ),
          ),
        ),
      ]),
    );
  }
}

// End of wizard_widgets.dart
