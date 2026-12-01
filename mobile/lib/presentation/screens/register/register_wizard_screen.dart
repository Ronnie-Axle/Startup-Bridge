import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';
import 'package:startup_bridge/data/models/registration_model.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';
import 'package:startup_bridge/presentation/screens/register/wizard_widgets.dart';
import 'package:startup_bridge/presentation/screens/register/steps/step1_identity.dart';
import 'package:startup_bridge/presentation/screens/register/steps/step2_targets.dart';
import 'package:startup_bridge/presentation/screens/register/steps/step3_stakeholders.dart';

const _stepLabels = ['Identity', 'Targets', 'Stakeholders'];

class RegisterWizardScreen extends StatefulWidget {
  /// When non-null, pre-populates the wizard from an existing charter (edit mode).
  final StartupCharter? initial;

  /// When non-null, edits the existing startup instead of creating a new one.
  final String? startupId;
  final StartupRepository? startupRepository;

  const RegisterWizardScreen({
    super.key,
    this.initial,
    this.startupId,
    this.startupRepository,
  });

  @override
  State<RegisterWizardScreen> createState() => _RegisterWizardScreenState();
}

class _RegisterWizardScreenState extends State<RegisterWizardScreen> {
  late StartupCharter _charter;
  int _step = 0;
  bool _saving = false;
  String? _createdStartupId;
  late final StartupRepository _startupRepository;

  final _pageCtrl = PageController();

  @override
  void initState() {
    super.initState();
    _charter = widget.initial ?? StartupCharter.empty();
    _startupRepository =
        widget.startupRepository ?? StartupRepository.fromEnv();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  // ── Validation ───────────────────────────────────────────────────────────

  String? _validate() {
    if (_step == 0) {
      if (_charter.name.trim().isEmpty) return 'Startup name is required.';
      if (_charter.sector.trim().isEmpty) return 'Sector is required.';
    }
    return null;
  }

  // ── Navigation ───────────────────────────────────────────────────────────

  void _goTo(int target) {
    setState(() => _step = target);
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void _next() {
    final err = _validate();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppTokens.statusRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_step < _stepLabels.length - 1) {
      _goTo(_step + 1);
    } else {
      _complete();
    }
  }

  void _back() {
    if (_step > 0) _goTo(_step - 1);
  }

  // ── Submission ───────────────────────────────────────────────────────────

  Future<void> _complete() async {
    setState(() => _saving = true);
    try {
      final payload = _charter.toApiUpdate();

      // Edit mode: update the existing startup and return the new charter.
      if (widget.startupId != null) {
        await _startupRepository.updateStartup(widget.startupId!, payload);
        if (!mounted) return;
        Navigator.of(context).pop(_charter);
        return;
      }

      final startup = await _startupRepository.createStartup(
        name: _charter.name,
        sector: _charter.sector,
        stage: _charter.stage.apiValue,
        description: _charter.tagline.isEmpty ? null : _charter.tagline,
        registrationNumber: _charter.registrationNumber,
      );
      final startupId = startup['id'] as String;
      // Persist the full charter (KPIs, goals, stakeholders, legal details).
      await _startupRepository.updateStartup(startupId, payload);
      _createdStartupId = startupId;
      if (mounted) _showSuccessSheet();
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      final message = response is Map && response['detail'] is String
          ? response['detail'] as String
          : 'Unable to register the startup. Check your connection and try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTokens.statusRed),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSuccessSheet() {
    final startupId = _createdStartupId!;
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
            top: const Radius.circular(AppTokens.r24)),
      ),
      builder: (_) => _SuccessSheet(
        name: _charter.name,
        startupId: _createdStartupId!,
        onGoHome: () {
          Navigator.of(context).pop();
          context.go('/?startupId=$startupId');
        },
        onViewProfile: () {
          Navigator.of(context).pop();
          context.go('/profile');
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        leading: _step == 0 ? BackButton(onPressed: () => context.pop()) : null,
        title: Text(
          widget.initial != null
              ? 'Edit Startup Charter'
              : 'Register Your Startup',
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: WizardProgress(current: _step, total: _stepLabels.length),
        ),
      ),
      body: PageWrapper(
        child: Column(
          children: [
            // ── Step indicator ──────────────────────────────────────────
            WizardStepIndicator(
              currentStep: _step,
              totalSteps: _stepLabels.length,
              labels: _stepLabels,
            ),

            // ── Page content ────────────────────────────────────────────
            Expanded(
              child: PageView(
                controller: _pageCtrl,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  Step1Identity(
                    charter: _charter,
                    onChanged: (c) => setState(() => _charter = c),
                  ),
                  Step2Targets(
                    charter: _charter,
                    onChanged: (c) => setState(() => _charter = c),
                  ),
                  Step3Stakeholders(
                    charter: _charter,
                    onChanged: (c) => setState(() => _charter = c),
                  ),
                ],
              ),
            ),

            // ── Nav bar ─────────────────────────────────────────────────
            WizardNavBar(
              step: _step,
              total: _stepLabels.length,
              onBack: _back,
              onNext: _next,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Success bottom sheet ──────────────────────────────────────────────────────

class _SuccessSheet extends StatelessWidget {
  final String name;
  final String startupId;
  final VoidCallback onGoHome;
  final VoidCallback onViewProfile;

  const _SuccessSheet({
    required this.name,
    required this.startupId,
    required this.onGoHome,
    required this.onViewProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.sp24, AppTokens.sp32, AppTokens.sp24, AppTokens.sp48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Success icon
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppTokens.statusGreenBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle,
                size: 40, color: AppTokens.statusGreen),
          ),
          const SizedBox(height: AppTokens.sp20),

          Text('Registration Complete! 🎉',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppTokens.sp8),

          Text(
            '$name has been registered on Startup Bridge.\n'
            'Your compliance routing and investor matching '
            'are ready to begin.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14, color: AppTokens.textSecond, height: 1.5),
          ),
          const SizedBox(height: AppTokens.sp32),

          FilledButton.icon(
            onPressed: onGoHome,
            icon: const Icon(Icons.dashboard),
            label: const Text('Go to Dashboard'),
          ),
          const SizedBox(height: AppTokens.sp12),
          OutlinedButton.icon(
            onPressed: onViewProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('View & Edit Profile'),
          ),
        ],
      ),
    );
  }
}
