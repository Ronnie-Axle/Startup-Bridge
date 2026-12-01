import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/repositories/investor_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

enum _InterestType {
  equitySeed,
  grantImpact,
  strategicRegulatory,
  pilotCustomer,
}

extension _InterestTypeX on _InterestType {
  String get label => switch (this) {
        _InterestType.equitySeed          => 'Equity / Seed Investment',
        _InterestType.grantImpact         => 'Grant / Impact Funding',
        _InterestType.strategicRegulatory => 'Strategic / Regulatory Partnership',
        _InterestType.pilotCustomer       => 'Pilot / Customer',
      };
  IconData get icon => switch (this) {
        _InterestType.equitySeed          => Icons.attach_money,
        _InterestType.grantImpact         => Icons.volunteer_activism,
        _InterestType.strategicRegulatory => Icons.handshake_outlined,
        _InterestType.pilotCustomer       => Icons.science_outlined,
      };
  String get apiValue => switch (this) {
        _InterestType.equitySeed          => 'equity',
        _InterestType.grantImpact         => 'grant',
        _InterestType.strategicRegulatory => 'partnership',
        _InterestType.pilotCustomer       => 'pilot',
      };
}

String _stageLabel(String stage) => switch (stage) {
      'idea' => 'Ideation',
      'mvp' => 'MVP',
      'early' => 'Early Revenue',
      'growth' => 'Growth',
      'scale' => 'Scale',
      _ => stage,
    };

class ConnectionRequestScreen extends StatefulWidget {
  final String startupId;
  final StartupRepository? startupRepository;
  final InvestorRepository? investorRepository;

  const ConnectionRequestScreen({
    super.key,
    required this.startupId,
    this.startupRepository,
    this.investorRepository,
  });

  @override
  State<ConnectionRequestScreen> createState() =>
      _ConnectionRequestScreenState();
}

class _ConnectionRequestScreenState
    extends State<ConnectionRequestScreen> {
  late final StartupRepository _startupRepository;
  late final InvestorRepository _investorRepository;

  _InterestType _type   = _InterestType.equitySeed;
  final _msgCtrl        = TextEditingController();
  bool _sending         = false;
  bool _sent            = false;

  bool _loadingStartup  = true;
  Map<String, dynamic>? _startup;

  @override
  void initState() {
    super.initState();
    _startupRepository =
        widget.startupRepository ?? StartupRepository.fromEnv();
    _investorRepository =
        widget.investorRepository ?? InvestorRepository.fromEnv();
    _loadStartup();
  }

  Future<void> _loadStartup() async {
    try {
      final data = await _startupRepository.getStartup(widget.startupId);
      if (!mounted) return;
      setState(() {
        _startup = data;
        _loadingStartup = false;
      });
    } on DioException {
      if (!mounted) return;
      setState(() => _loadingStartup = false);
    }
  }

  String _subtitle(Map<String, dynamic> m) {
    final parts = <String>[];
    final sector = m['sector'] as String?;
    final stage = m['stage'] as String?;
    final district = m['district'] as String?;
    if (sector != null && sector.isNotEmpty) parts.add(sector);
    if (stage != null && stage.isNotEmpty) parts.add(_stageLabel(stage));
    if (district != null && district.isNotEmpty) parts.add(district);
    return parts.join(' · ');
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_msgCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write a brief intro message.'),
          backgroundColor: AppTokens.statusAmber,
        ),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await _investorRepository.createConnection(
        startupId: widget.startupId,
        interestType: _type.apiValue,
        message: _msgCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sent = true;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final detail = (data is Map && data['detail'] is String)
          ? data['detail'] as String
          : 'Unable to send your request. Please try again.';
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(detail), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    if (_sent) return _SuccessView(onDone: () => context.go('/investor/dashboard'));

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(title: const Text('Connect with Startup')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: ListView(
            padding: EdgeInsets.symmetric(
                horizontal: wide ? AppTokens.sp32 : AppTokens.sp20,
                vertical: AppTokens.sp20),
            children: [
              // ── Startup header ─────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppTokens.sp16),
                decoration: BoxDecoration(
                  color: AppTokens.tintLight,
                  borderRadius: AppTokens.card,
                  border: Border.all(color: AppTokens.brand.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppTokens.brand,
                      borderRadius: AppTokens.sm,
                    ),
                    child: const Icon(Icons.business,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: AppTokens.sp12),
                  Expanded(child: _headerText()),
                  const Icon(Icons.verified,
                      size: 20, color: AppTokens.brand),
                ]),
              ),
              const SizedBox(height: AppTokens.sp24),

              // ── Interest type ─────────────────────────────────────
              Text('Interest Type',
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: AppTokens.sp12),
              ..._InterestType.values.map((t) {
                final selected = _type == t;
                return GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: AppTokens.sp8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.sp16, vertical: AppTokens.sp14),
                    decoration: BoxDecoration(
                      color: selected ? AppTokens.tintLight : AppTokens.surface,
                      borderRadius: AppTokens.sm,
                      border: Border.all(
                        color: selected ? AppTokens.brand : AppTokens.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(children: [
                      Icon(t.icon,
                          size: 20,
                          color: selected
                              ? AppTokens.brand
                              : AppTokens.textSecond),
                      const SizedBox(width: AppTokens.sp12),
                      Expanded(
                        child: Text(t.label,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? AppTokens.brand
                                    : AppTokens.textPrimary)),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle,
                            size: 18, color: AppTokens.brand),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: AppTokens.sp24),

              // ── Intro message ─────────────────────────────────────
              Text('Intro Message',
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: AppTokens.sp8),
              const Text(
                'Briefly introduce yourself and explain why you are interested '
                'in this startup. The founder will see this before accepting.',
                style: TextStyle(
                    fontSize: 13,
                    color: AppTokens.textSecond,
                    height: 1.4),
              ),
              const SizedBox(height: AppTokens.sp12),
              TextFormField(
                controller: _msgCtrl,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Hi, I lead investments at Catalyst Fund. '
                      'We focus on early-stage fintech across East Africa '
                      'and believe your USSD-first approach is well-positioned…',
                ),
              ),
              const SizedBox(height: AppTokens.sp32),

              // ── Send CTA ──────────────────────────────────────────
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_outlined),
                label: Text(_sending
                    ? 'Sending…'
                    : 'Send Connection Request'),
              ),
              const SizedBox(height: AppTokens.sp12),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(height: AppTokens.sp32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerText() {
    if (_loadingStartup) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: 140,
          child: LinearProgressIndicator(minHeight: 4),
        ),
      );
    }
    final startup = _startup;
    if (startup == null) {
      return const Text('Startup details unavailable',
          style: TextStyle(fontSize: 13, color: AppTokens.textSecond));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text((startup['name'] as String?) ?? 'Startup',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTokens.textPrimary)),
          const SizedBox(height: AppTokens.sp4),
          Text(_subtitle(startup),
              style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.textSecond)),
        ]);
  }
}

// ── Success view ──────────────────────────────────────────────────────────────

class _SuccessView extends StatelessWidget {
  final VoidCallback onDone;
  const _SuccessView({required this.onDone});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTokens.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.sp32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72, height: 72,
                  decoration: const BoxDecoration(
                    color: AppTokens.statusGreenBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle,
                      size: 40, color: AppTokens.statusGreen),
                ),
                const SizedBox(height: AppTokens.sp20),
                const Text(
                  'Request Sent!',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppTokens.textPrimary),
                ),
                const SizedBox(height: AppTokens.sp12),
                const Text(
                  'Your connection request has been sent.\n'
                  'The startup will review and respond shortly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14,
                      color: AppTokens.textSecond,
                      height: 1.5),
                ),
                const SizedBox(height: AppTokens.sp32),
                FilledButton.icon(
                  onPressed: onDone,
                  icon: const Icon(Icons.dashboard_outlined),
                  label: const Text('Back to Dashboard'),
                ),
              ],
            ),
          ),
        ),
      );
}
