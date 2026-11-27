import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/models/registration_model.dart';
import 'package:startup_bridge/presentation/screens/register/register_wizard_screen.dart';

import 'dart:typed_data';

// ── Demo fixture — replaced by API data in production ─────────────────────────
final _demoCharter = StartupCharter(
  name: 'Kampala FinTech Ltd',
  tagline: 'Mobile-first finance for unbanked Ugandans',
  sector: 'Financial Technology',
  stage: StartupStageReg.mvp,
  legalStatus: LegalStatus.registeredUrsb,
  registrationNumber: 'UG-2024-003412',
  tinNumber: '1000234567',
  founderEmail: 'founder@kft.ug',
  kpiTargets: [
    KpiTarget(
        id: '1',
        name: 'Monthly Revenue Target',
        value: 50000,
        unit: KpiUnit.usd,
        targetDate: DateTime(2027, 6, 30)),
    KpiTarget(
        id: '2',
        name: 'Active Users Milestone',
        value: 10000,
        unit: KpiUnit.users,
        targetDate: DateTime(2027, 3, 31)),
    KpiTarget(
        id: '3',
        name: 'Seed Funding Target',
        value: 500000,
        unit: KpiUnit.usd),
  ],
  goals: [
    StrategicGoal(
        id: 'g1',
        title: 'Complete URSB full compliance submission',
        horizon: GoalHorizon.shortTerm,
        achieved: true),
    StrategicGoal(
        id: 'g2',
        title: 'Launch USSD pilot with 500 beta users',
        horizon: GoalHorizon.shortTerm),
    StrategicGoal(
        id: 'g3',
        title: 'Close seed round (USD 500K)',
        horizon: GoalHorizon.annual),
    StrategicGoal(
        id: 'g4',
        title: 'Obtain BOU mobile money licence',
        horizon: GoalHorizon.annual),
  ],
  stakeholders: [
    Stakeholder(
        id: 's1',
        name: 'Catalyst Fund',
        group: StakeholderGroup.investor,
        role: 'Lead Investor',
        engagementGoal: 'Seed funding',
        priority: 1),
    Stakeholder(
        id: 's2',
        name: 'URSB',
        group: StakeholderGroup.regulator,
        role: 'Registration Desk',
        engagementGoal: 'Company incorporation clearance',
        priority: 1),
    Stakeholder(
        id: 's3',
        name: 'URA',
        group: StakeholderGroup.regulator,
        role: 'Tax Desk',
        engagementGoal: 'TIN & VAT registration',
        priority: 1),
    Stakeholder(
        id: 's4',
        name: 'BOU',
        group: StakeholderGroup.regulator,
        role: 'Mobile Money Licensing',
        engagementGoal: 'BOU mobile money licence',
        priority: 2),
    Stakeholder(
        id: 's5',
        name: 'Stanbic Bank Uganda',
        group: StakeholderGroup.customer,
        role: 'Banking partner',
        engagementGoal: 'API integration pilot',
        priority: 2),
  ],
);

// ── Screen ────────────────────────────────────────────────────────────────────

class StartupProfileScreen extends StatefulWidget {
  const StartupProfileScreen({super.key});

  @override
  State<StartupProfileScreen> createState() => _StartupProfileScreenState();
}

class _StartupProfileScreenState extends State<StartupProfileScreen>
    with SingleTickerProviderStateMixin {
  StartupCharter _charter = _demoCharter;
  late final TabController _tabs = TabController(length: 3, vsync: this);

  // ── Photo state ───────────────────────────────────────────────────────────
  Uint8List? _photoBytes;
  bool _uploadingPhoto = false;

  // ── Status / bio state ────────────────────────────────────────────────────
  String _status = 'Actively Fundraising';
  final _statusNote = TextEditingController(
      text: 'Prepping URSB/URA docs & seeking Q1 seed intro.');
  bool _editingStatus = false;
  bool _savingStatus  = false;
  bool _statusSaved   = false;

  static const _statusOptions = [
    'Actively Fundraising',
    'Compliance Review in Progress',
    'Open to Partnerships',
    'Building MVP',
    'Stealth / Not Raising',
  ];

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      setState(() => _photoBytes = result.files.single.bytes);
      // TODO: POST multipart to /startups/{id}/logo for MinIO upload
    }
  }

  Future<void> _saveStatus() async {
    setState(() => _savingStatus = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      _savingStatus = false;
      _editingStatus = false;
      _statusSaved = true;
    });
    Future.delayed(const Duration(seconds: 2),
        () { if (mounted) setState(() => _statusSaved = false); });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _statusNote.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Startup Profile'),
        actions: [
          FilledButton.icon(
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => RegisterWizardScreen(initial: _charter),
                ),
              );
              // In production: reload from API; for demo, charter is unchanged
            },
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Charter'),
            style: FilledButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.sp12, vertical: AppTokens.sp8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: AppTokens.sp12),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppTokens.brand,
          labelColor: AppTokens.brand,
          unselectedLabelColor: AppTokens.textSecond,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Targets & Goals'),
            Tab(text: 'Stakeholders'),
          ],
        ),
      ),
      body: PageWrapper(
        child: TabBarView(
          controller: _tabs,
          children: [
            _OverviewTab(
              charter: _charter,
              photoBytes: _photoBytes,
              onPickPhoto: _pickPhoto,
              uploadingPhoto: _uploadingPhoto,
              status: _status,
              statusOptions: _statusOptions,
              onStatusChanged: (v) => setState(() => _status = v),
              statusNote: _statusNote,
              editingStatus: _editingStatus,
              onEditStatus: () => setState(() => _editingStatus = true),
              onSaveStatus: _saveStatus,
              savingStatus: _savingStatus,
              statusSaved: _statusSaved,
            ),
            _TargetsTab(charter: _charter),
            _StakeholdersTab(charter: _charter),
          ],
        ),
      ),
    );
  }
}

// ── Tab 1: Overview ───────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  final StartupCharter charter;
  final Uint8List? photoBytes;
  final VoidCallback onPickPhoto;
  final bool uploadingPhoto;
  final String status;
  final List<String> statusOptions;
  final ValueChanged<String> onStatusChanged;
  final TextEditingController statusNote;
  final bool editingStatus;
  final VoidCallback onEditStatus;
  final VoidCallback onSaveStatus;
  final bool savingStatus;
  final bool statusSaved;

  const _OverviewTab({
    required this.charter,
    required this.photoBytes,
    required this.onPickPhoto,
    required this.uploadingPhoto,
    required this.status,
    required this.statusOptions,
    required this.onStatusChanged,
    required this.statusNote,
    required this.editingStatus,
    required this.onEditStatus,
    required this.onSaveStatus,
    required this.savingStatus,
    required this.statusSaved,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        // ── Photo + status card ────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(AppTokens.sp16),
          decoration: BoxDecoration(
            color: AppTokens.surface,
            borderRadius: AppTokens.card,
            border: Border.all(color: AppTokens.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Logo / photo ──────────────────────────────────────
              GestureDetector(
                onTap: onPickPhoto,
                child: Stack(
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        color: AppTokens.tintLight,
                        borderRadius: BorderRadius.circular(AppTokens.r16),
                        border: Border.all(color: AppTokens.border),
                        image: photoBytes != null
                            ? DecorationImage(
                                image: MemoryImage(photoBytes!),
                                fit: BoxFit.cover)
                            : null,
                      ),
                      child: photoBytes == null
                          ? const Icon(Icons.business,
                              size: 34, color: AppTokens.brand)
                          : null,
                    ),
                    Positioned(
                      bottom: 0, right: 0,
                      child: Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          color: AppTokens.brand,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppTokens.surface, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt,
                            size: 12, color: Colors.white),
                      ),
                    ),
                    if (uploadingPhoto)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black38,
                            borderRadius:
                                BorderRadius.circular(AppTokens.r16),
                          ),
                          child: const Center(
                            child: SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.sp16),

              // ── Name + status badge ───────────────────────────────
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(charter.name,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTokens.textPrimary)),
                  const SizedBox(height: AppTokens.sp4),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.sp8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTokens.tintLight,
                        borderRadius: AppTokens.chip,
                      ),
                      child: Text(status,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTokens.brand)),
                    ),
                    if (!editingStatus) ...[
                      const SizedBox(width: AppTokens.sp6),
                      GestureDetector(
                        onTap: onEditStatus,
                        child: const Icon(Icons.edit_outlined,
                            size: 14, color: AppTokens.textSecond),
                      ),
                    ],
                  ]),
                ]),
              ),
            ]),

            // ── Status editing ────────────────────────────────────────
            if (editingStatus) ...[
              const SizedBox(height: AppTokens.sp14),
              const Divider(height: 1),
              const SizedBox(height: AppTokens.sp14),

              // Status dropdown
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(
                    labelText: 'Status', isDense: true),
                items: statusOptions
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) { if (v != null) onStatusChanged(v); },
              ),
              const SizedBox(height: AppTokens.sp10),

              // Custom note
              TextFormField(
                controller: statusNote,
                maxLines: 2,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Status note (optional)',
                  hintText: 'e.g. Prepping URSB/URA docs & seeking Q1 seed intro.',
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppTokens.sp10),

              // Save / cancel row
              Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: savingStatus ? null : onSaveStatus,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                    child: savingStatus
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Save Status'),
                  ),
                ),
              ]),
            ],

            // ── Saved confirmation ────────────────────────────────────
            if (statusSaved) ...[
              const SizedBox(height: AppTokens.sp10),
              Row(children: const [
                Icon(Icons.check_circle,
                    size: 14, color: AppTokens.statusGreen),
                SizedBox(width: AppTokens.sp6),
                Text('Status saved',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppTokens.statusGreen,
                        fontWeight: FontWeight.w600)),
              ]),
            ],

            // ── Status note display (not editing) ─────────────────────
            if (!editingStatus && statusNote.text.isNotEmpty) ...[
              const SizedBox(height: AppTokens.sp10),
              Text(statusNote.text,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.textSecond,
                      height: 1.4,
                      fontStyle: FontStyle.italic)),
            ],
          ]),
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── Identity card ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(AppTokens.sp20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTokens.brand, Color(0xFF3B82F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: AppTokens.card,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: AppTokens.sm,
                ),
                child: const Icon(Icons.rocket_launch,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: AppTokens.sp16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(charter.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  if (charter.tagline.isNotEmpty)
                    Text(charter.tagline,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12)),
                ]),
              ),
            ]),
            const SizedBox(height: AppTokens.sp16),
            Wrap(spacing: AppTokens.sp8, runSpacing: AppTokens.sp6, children: [
              _WhiteChip(charter.sector),
              _WhiteChip(charter.stage.label),
              _WhiteChip(charter.legalStatus.label),
            ]),
          ]),
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── Legal details ──────────────────────────────────────────────
        _ProfileCard(
          title: 'Legal & Registration',
          icon: Icons.verified_outlined,
          children: [
            _DetailRow('Status', charter.legalStatus.label),
            if (charter.registrationNumber != null)
              _DetailRow('URSB Reg. #', charter.registrationNumber!),
            if (charter.tinNumber != null)
              _DetailRow('TIN (URA)', charter.tinNumber!),
            if (charter.founderEmail != null)
              _DetailRow('Contact', charter.founderEmail!),
          ],
        ),
        const SizedBox(height: AppTokens.sp12),

        // ── Quick stats ───────────────────────────────────────────────
        _ProfileCard(
          title: 'Charter Summary',
          icon: Icons.bar_chart_outlined,
          children: [
            _DetailRow('KPI Targets',    '${charter.kpiTargets.length} defined'),
            _DetailRow('Strategic Goals',
                '${charter.goals.length} goals · '
                '${charter.goals.where((g) => g.achieved).length} achieved'),
            _DetailRow('Stakeholders',   '${charter.stakeholders.length} tagged'),
          ],
        ),
        const SizedBox(height: AppTokens.sp12),

        // ── Environment ────────────────────────────────────────────────
        _ProfileCard(
          title: 'Environment',
          icon: Icons.settings_outlined,
          children: [
            _DetailRow('API URL', ApiConstants.baseUrl),
            _DetailRow('Version', '1.0.0+1'),
          ],
        ),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }
}

// ── Tab 2: Targets & Goals ────────────────────────────────────────────────────

class _TargetsTab extends StatelessWidget {
  final StartupCharter charter;
  const _TargetsTab({required this.charter});

  @override
  Widget build(BuildContext context) {
    final short = charter.goals
        .where((g) => g.horizon == GoalHorizon.shortTerm)
        .toList();
    final annual = charter.goals
        .where((g) => g.horizon == GoalHorizon.annual)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        // ── KPI targets ────────────────────────────────────────────────
        _SectionLabel('KPI Targets (${charter.kpiTargets.length})'),
        const SizedBox(height: AppTokens.sp8),
        if (charter.kpiTargets.isEmpty)
          _EmptyState('No KPI targets defined.',
              'Tap Edit Charter to add measurable targets.'),
        ...charter.kpiTargets.map((k) => _KpiTile(kpi: k)),
        const SizedBox(height: AppTokens.sp20),

        // ── Short-term ─────────────────────────────────────────────────
        _SectionLabel('3–6 Month Milestones (${short.length})'),
        const SizedBox(height: AppTokens.sp8),
        if (short.isEmpty)
          _EmptyState('No short-term milestones.', ''),
        ...short.map((g) => _GoalTile(goal: g)),
        const SizedBox(height: AppTokens.sp20),

        // ── Annual ─────────────────────────────────────────────────────
        _SectionLabel('12-Month Objectives (${annual.length})'),
        const SizedBox(height: AppTokens.sp8),
        if (annual.isEmpty)
          _EmptyState('No annual objectives.', ''),
        ...annual.map((g) => _GoalTile(goal: g)),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final KpiTarget kpi;
  const _KpiTile({required this.kpi});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp8),
        padding: const EdgeInsets.all(AppTokens.sp12),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: const Icon(Icons.flag, size: 20, color: AppTokens.brand),
          ),
          const SizedBox(width: AppTokens.sp12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(kpi.name,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              Text(
                '${kpi.value.toStringAsFixed(kpi.value.truncateToDouble() == kpi.value ? 0 : 2)} ${kpi.unit.label}'
                '${kpi.targetDate != null ? ' · by ${kpi.targetDate!.day}/${kpi.targetDate!.month}/${kpi.targetDate!.year}' : ''}',
                style: const TextStyle(
                    fontSize: 12, color: AppTokens.textSecond),
              ),
            ]),
          ),
        ]),
      );
}

class _GoalTile extends StatelessWidget {
  final StrategicGoal goal;
  const _GoalTile({required this.goal});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp8),
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
        decoration: BoxDecoration(
          color: goal.achieved ? AppTokens.statusGreenBg : AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(
              color: goal.achieved
                  ? AppTokens.statusGreen.withValues(alpha: 0.3)
                  : AppTokens.border),
        ),
        child: Row(children: [
          Icon(
            goal.achieved ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: goal.achieved
                ? AppTokens.statusGreen
                : AppTokens.textSecond,
          ),
          const SizedBox(width: AppTokens.sp10),
          Expanded(
            child: Text(
              goal.title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: goal.achieved ? AppTokens.statusGreen : AppTokens.textPrimary,
                decoration:
                    goal.achieved ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ]),
      );
}

// ── Tab 3: Stakeholders ───────────────────────────────────────────────────────

class _StakeholdersTab extends StatelessWidget {
  final StartupCharter charter;
  const _StakeholdersTab({required this.charter});

  @override
  Widget build(BuildContext context) {
    final grouped = <StakeholderGroup, List<Stakeholder>>{};
    for (final s in charter.stakeholders) {
      grouped.putIfAbsent(s.group, () => []).add(s);
    }

    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        if (charter.stakeholders.isEmpty)
          _EmptyState(
            'No stakeholders tagged.',
            'Tap Edit Charter to add investors, regulators, and partners.',
          ),
        ...StakeholderGroup.values
            .where((g) => (grouped[g] ?? []).isNotEmpty)
            .map((g) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('${g.icon}  ${g.label}'),
                    const SizedBox(height: AppTokens.sp8),
                    ...(grouped[g] ?? []).map((s) => _StakeholderTile(s: s)),
                    const SizedBox(height: AppTokens.sp16),
                  ],
                )),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }
}

class _StakeholderTile extends StatelessWidget {
  final Stakeholder s;
  const _StakeholderTile({required this.s});

  Color get _priorityColor => switch (s.priority) {
        1 => AppTokens.statusRed,
        2 => AppTokens.statusAmber,
        _ => AppTokens.statusGreen,
      };

  String get _priorityLabel => switch (s.priority) {
        1 => 'High',
        2 => 'Medium',
        _ => 'Low',
      };

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp8),
        padding: const EdgeInsets.all(AppTokens.sp12),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 10, height: 10,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
                color: _priorityColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppTokens.sp10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(children: [
                Text(s.name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(width: AppTokens.sp8),
                StatusBadge(
                    label: _priorityLabel,
                    color: _priorityColor,
                    bgColor: _priorityColor.withValues(alpha: 0.12)),
              ]),
              if (s.role != null)
                Text(s.role!,
                    style: const TextStyle(
                        fontSize: 12, color: AppTokens.textSecond)),
              if (s.engagementGoal != null) ...[
                const SizedBox(height: AppTokens.sp4),
                Row(children: [
                  const Icon(Icons.arrow_right, size: 14,
                      color: AppTokens.brand),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(s.engagementGoal!,
                        style: const TextStyle(
                            fontSize: 12, color: AppTokens.brand)),
                  ),
                ]),
              ],
            ]),
          ),
        ]),
      );
}

// ── Shared micro-widgets ──────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _ProfileCard(
      {required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppTokens.sp16),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.card,
          border: Border.all(color: AppTokens.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 16, color: AppTokens.brand),
            const SizedBox(width: AppTokens.sp8),
            Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.textPrimary)),
          ]),
          const SizedBox(height: AppTokens.sp12),
          const Divider(height: 1),
          const SizedBox(height: AppTokens.sp12),
          ...children,
        ]),
      );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
        child: Row(children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppTokens.textSecond)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ]),
      );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTokens.textSecond),
      );
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  const _EmptyState(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.sp12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 13, color: AppTokens.textSecond)),
          if (subtitle.isNotEmpty)
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 12, color: AppTokens.textDisabled)),
        ]),
      );
}

class _WhiteChip extends StatelessWidget {
  final String label;
  const _WhiteChip(this.label);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp10, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: AppTokens.chip,
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600)),
      );
}
