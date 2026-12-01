import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

const _deskMeta = {
  'URSB': _DeskMeta('Uganda Registration Services Bureau', Icons.business,
      'All companies operating in Uganda must register with the URSB. '
          'The bureau issues the Certificate of Incorporation, trading licences, and '
          'business name registrations.',
      ['Certificate of Incorporation', 'Memorandum & Articles of Association',
       'Form 20 (Annual Return)', 'Business Name Registration']),
  'URA': _DeskMeta('Uganda Revenue Authority', Icons.receipt_long,
      'Every business must obtain a Tax Identification Number (TIN) from URA '
          'and file returns. Financial services companies face additional obligations '
          'under the Income Tax and VAT Acts.',
      ['TIN Registration Certificate', 'Tax Clearance Certificate',
       'VAT Registration (if turnover > UGX 150M)', 'PAYE Registration']),
  'NEMA': _DeskMeta('National Environment Management Authority', Icons.eco,
      'Businesses that may impact the environment must obtain an Environmental '
          'Impact Assessment certificate. This applies to manufacturing, mining, '
          'construction, agribusiness, and waste management.',
      ['Environmental Impact Assessment Report', 'EIA Certificate',
       'Waste Management Plan', 'Annual Environmental Audit']),
  'FIA': _DeskMeta('Financial Intelligence Authority', Icons.account_balance,
      'All financial services providers, remittance operators, and payment '
          'service companies must register with the FIA and implement AML/CFT '
          'programmes.',
      ['AML/CFT Policy', 'Customer Due Diligence Procedures',
       'FIA Registration Certificate', 'Beneficial Ownership Declaration']),
  'BOU': _DeskMeta('Bank of Uganda', Icons.attach_money,
      'Deposit-taking institutions, credit institutions, mobile money operators, '
          'and forex bureaux must be licensed by BOU.',
      ['BOU Licence Application', 'Minimum Capital Evidence',
       'Business Plan & Financial Projections', 'Fit & Proper Forms for Directors']),
  'UCC': _DeskMeta('Uganda Communications Commission', Icons.cell_tower,
      'Telecoms operators, internet service providers, broadcasters, and postal '
          'operators require licences from the UCC.',
      ['UCC Licence Application', 'Network Diagram', 'Technical Specifications',
       'Spectrum Frequency Assignment Request']),
  'PPDA': _DeskMeta('Public Procurement & Disposal', Icons.gavel,
      'Companies wishing to supply goods or services to the Government of Uganda '
          'must register on the PPDA Provider Register.',
      ['PPDA Registration Form', 'Company Profile', 'Audited Financial Statements (3 years)',
       'Tax Clearance Certificate', 'Professional Certifications']),
  'UNBS': _DeskMeta('Uganda National Bureau of Standards', Icons.verified,
      'Manufacturers and importers of regulated products must obtain product '
          'certification from UNBS before placing goods on the Ugandan market.',
      ['Product Sample Submission', 'Factory Inspection Report',
       'UNBS Quality Mark Licence', 'Technical Dossier']),
};

class _DeskMeta {
  final String name;
  final IconData icon;
  final String description;
  final List<String> requirements;
  const _DeskMeta(this.name, this.icon, this.description, this.requirements);
}

class DeskDetailScreen extends StatefulWidget {
  final String deskCode;
  final String startupId;
  final StartupRepository? startupRepository;

  const DeskDetailScreen({
    super.key,
    required this.deskCode,
    required this.startupId,
    this.startupRepository,
  });

  @override
  State<DeskDetailScreen> createState() => _DeskDetailScreenState();
}

class _DeskDetailScreenState extends State<DeskDetailScreen> {
  late final StartupRepository _startupRepository;

  String _complianceStatus = 'pending';
  List<Map<String, dynamic>> _checks = [];
  bool _loading = true;
  String? _error;
  String? _startupId;

  String get _id => _startupId ?? widget.startupId;

  @override
  void initState() {
    super.initState();
    _startupRepository =
        widget.startupRepository ?? StartupRepository.fromEnv();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _startupId ??= await StartupRepository.resolveCurrentId(widget.startupId);
      final compliance =
          await _startupRepository.getComplianceStatus(_id);
      final checks = await _startupRepository.getChecks(_id);
      if (!mounted) return;
      setState(() {
        _complianceStatus =
            compliance['compliance_status']?.toString() ?? 'pending';
        _checks = checks
            .where((check) =>
                check['regulatory_desk']?.toString() == widget.deskCode)
            .toList();
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load desk status.';
        _loading = false;
      });
    }
  }

  /// A requirement counts as submitted when any check for this desk mentions
  /// it in its details or recommendations (case-insensitive).
  bool _isSubmitted(String requirement) {
    final needle = requirement.toLowerCase();
    return _checks.any((check) {
      final recommendations =
          (check['recommendations'] as List<dynamic>? ?? const []);
      final haystack = [
        check['details']?.toString() ?? '',
        ...recommendations.map((r) => r.toString()),
      ].join(' ').toLowerCase();
      return haystack.contains(needle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final meta = _deskMeta[widget.deskCode];
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    if (meta == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.deskCode)),
        body: const Center(child: Text('Unknown regulatory desk.')),
      );
    }

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.deskCode)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.deskCode)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              const SizedBox(height: AppTokens.sp8),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final submittedDocs =
        meta.requirements.where(_isSubmitted).toSet();

    final history = _checks.map((check) {
      final createdAt = check['created_at']?.toString() ?? '';
      final date =
          createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt;
      final name = check['check_name']?.toString() ?? '';
      final event = name.isNotEmpty ? name : (check['details']?.toString() ?? '');
      final result = check['result']?.toString() ?? '';
      final (icon, color) = switch (result) {
        'pass' => (Icons.check_circle, AppTokens.statusCompliant),
        'fail' => (Icons.error, AppTokens.statusActionRequired),
        'warning' => (Icons.warning_amber, AppTokens.statusInReview),
        _ => (Icons.pending, AppTokens.brand),
      };
      return _HistoryTile(date: date, event: event, icon: icon, color: color);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deskCode),
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/docs/upload/$_id'),
            icon: const Icon(Icons.upload_file, size: 16, color: Colors.white),
            label: const Text('Upload', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
          vertical: AppTokens.sp16,
        ),
        children: [
          // ── Agency header card ───────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp20),
              child: Row(children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: cs.primaryContainer,
                  child: Icon(meta.icon,
                      color: cs.onPrimaryContainer, size: 24),
                ),
                const SizedBox(width: AppTokens.sp16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.deskCode,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(meta.name,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                StatusBadge.fromStatus(_complianceStatus),
              ]),
            ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Description ──────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: AppTokens.sp8),
                  Text(meta.description,
                      style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Requirements checklist ───────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Required Documents',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: cs.onSurfaceVariant)),
                      Text(
                          '${submittedDocs.length}/${meta.requirements.length} submitted',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: cs.primary)),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sp8),
                  LinearProgressIndicator(
                    value: meta.requirements.isEmpty
                        ? 0
                        : submittedDocs.length / meta.requirements.length,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: AppTokens.sp12),
                  ...meta.requirements.map((req) {
                    final done = _isSubmitted(req);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        done ? Icons.check_circle : Icons.radio_button_unchecked,
                        size: 20,
                        color: done
                            ? AppTokens.statusCompliant
                            : AppTokens.textSecond,
                      ),
                      title: Text(req,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTokens.textPrimary,
                            decoration:
                                done ? TextDecoration.lineThrough : null,
                          )),
                      trailing: done
                          ? null
                          : TextButton(
                              onPressed: () =>
                                  context.go('/docs/upload/$_id'),
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: AppTokens.sp8),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Upload', style: TextStyle(fontSize: 12)),
                            ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── History ──────────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Status History',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: AppTokens.sp8),
                  if (history.isEmpty)
                    Text('No activity yet.',
                        style: TextStyle(
                            fontSize: 13, color: cs.onSurfaceVariant))
                  else
                    ...history,
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp32),

          // ── Primary CTA ───────────────────────────────────────────────
          FilledButton.icon(
            onPressed: () => context.go('/docs/upload/$_id'),
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload Required Document'),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final String date;
  final String event;
  final IconData icon;
  final Color color;
  const _HistoryTile(
      {required this.date, required this.event,
       required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.sp8),
      child: Row(children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppTokens.sp8),
        Expanded(child: Text(event, style: const TextStyle(fontSize: 13))),
        Text(date,
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
      ]),
    );
  }
}
