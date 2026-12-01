import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/models/registration_model.dart';
import 'package:startup_bridge/presentation/screens/register/wizard_widgets.dart';
import 'package:uuid/uuid.dart';

class Step3Stakeholders extends StatefulWidget {
  final StartupCharter charter;
  final ValueChanged<StartupCharter> onChanged;

  const Step3Stakeholders({
    super.key,
    required this.charter,
    required this.onChanged,
  });

  @override
  State<Step3Stakeholders> createState() => _Step3StakeholdersState();
}

class _Step3StakeholdersState extends State<Step3Stakeholders> {
  late final List<Stakeholder> _stakeholders =
      List.from(widget.charter.stakeholders);
  static const _uuid = Uuid();

  void _emit() =>
      widget.onChanged(widget.charter.copyWith(stakeholders: _stakeholders));

  void _add(StakeholderGroup group) {
    setState(() => _stakeholders.add(Stakeholder(
          id: _uuid.v4(),
          name: '',
          group: group,
        )));
    _emit();
  }

  void _update(int i, Stakeholder s) {
    setState(() => _stakeholders[i] = s);
    _emit();
  }

  void _remove(int i) {
    setState(() => _stakeholders.removeAt(i));
    _emit();
  }

  List<_IndexedStakeholder> _byGroup(StakeholderGroup g) => _stakeholders
      .asMap()
      .entries
      .where((e) => e.value.group == g)
      .map((e) => _IndexedStakeholder(e.key, e.value))
      .toList();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        // Info banner
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
          decoration: BoxDecoration(
            color: AppTokens.statusBlueBg,
            borderRadius: AppTokens.sm,
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: AppTokens.statusBlue),
              SizedBox(width: AppTokens.sp8),
              Expanded(
                child: Text(
                  'Tag the stakeholders most important to your startup — '
                  'regulators, investors, customers, and advisors. '
                  'These drive your compliance desk routing and investor matching.',
                  style: TextStyle(
                      fontSize: 12, color: AppTokens.statusBlue, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── One section per group ──────────────────────────────────────
        ...StakeholderGroup.values.map((group) => Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.sp16),
              child: WizardSection(
                icon: _groupIcon(group),
                title: group.label,
                subtitle: _groupHint(group),
                children: [
                  if (_byGroup(group).isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.sp8),
                      child: Text(
                        'No ${group.label.toLowerCase()} added yet.',
                        style: const TextStyle(
                            fontSize: 13, color: AppTokens.textSecond),
                      ),
                    ),
                  ..._byGroup(group).map((is_) => _StakeholderCard(
                        indexed: is_,
                        onChanged: (s) => _update(is_.index, s),
                        onDelete: () => _remove(is_.index),
                      )),
                  const SizedBox(height: AppTokens.sp4),
                  OutlinedButton.icon(
                    onPressed: () => _add(group),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text('Add ${group.label}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.sp12, vertical: AppTokens.sp8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            )),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }

  IconData _groupIcon(StakeholderGroup g) => switch (g) {
        StakeholderGroup.investor => Icons.attach_money,
        StakeholderGroup.regulator => Icons.shield_outlined,
        StakeholderGroup.customer => Icons.handshake_outlined,
        StakeholderGroup.team => Icons.person_outline,
      };

  String _groupHint(StakeholderGroup g) => switch (g) {
        StakeholderGroup.investor => 'Angels, VCs, impact funds, grants',
        StakeholderGroup.regulator =>
          'URSB, URA, NEMA, FIA, BOU, UCC, PPDA, UNBS',
        StakeholderGroup.customer =>
          'Target customers, pilot partners, distributors',
        StakeholderGroup.team => 'Co-founders, advisors, board members',
      };
}

// ── Indexed stakeholder (carries its list index) ──────────────────────────────

class _IndexedStakeholder {
  final int index;
  final Stakeholder stakeholder;
  const _IndexedStakeholder(this.index, this.stakeholder);
}

// ── Stakeholder card ──────────────────────────────────────────────────────────

class _StakeholderCard extends StatefulWidget {
  final _IndexedStakeholder indexed;
  final ValueChanged<Stakeholder> onChanged;
  final VoidCallback onDelete;

  const _StakeholderCard({
    required this.indexed,
    required this.onChanged,
    required this.onDelete,
  });

  @override
  State<_StakeholderCard> createState() => _StakeholderCardState();
}

class _StakeholderCardState extends State<_StakeholderCard> {
  late TextEditingController _name;
  late TextEditingController _role;
  late TextEditingController _goal;
  late TextEditingController _contact;
  late TextEditingController _notes;
  late int _priority;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    final s = widget.indexed.stakeholder;
    _name = TextEditingController(text: s.name);
    _role = TextEditingController(text: s.role ?? '');
    _goal = TextEditingController(text: s.engagementGoal ?? '');
    _contact = TextEditingController(text: s.contact ?? '');
    _notes = TextEditingController(text: s.notes ?? '');
    _priority = s.priority;
    _expanded = s.name.isEmpty;
  }

  Stakeholder get _s => widget.indexed.stakeholder;

  void _emit() => widget.onChanged(_s.copyWith(
        name: _name.text.trim(),
        role: _role.text.trim().isEmpty ? null : _role.text.trim(),
        engagementGoal: _goal.text.trim().isEmpty ? null : _goal.text.trim(),
        contact: _contact.text.trim().isEmpty ? null : _contact.text.trim(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        priority: _priority,
      ));

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _goal.dispose();
    _contact.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = switch (_priority) {
      1 => AppTokens.statusRed,
      2 => AppTokens.statusAmber,
      _ => AppTokens.statusGreen,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.sp10),
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: AppTokens.sm,
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Collapsed header ─────────────────────────────────────────
        InkWell(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AppTokens.r8)),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
            child: Row(children: [
              // Priority dot
              Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: priorityColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppTokens.sp8),
              Expanded(
                child: Text(
                  _name.text.isEmpty ? 'New stakeholder…' : _name.text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: _name.text.isEmpty
                        ? AppTokens.textSecond
                        : AppTokens.textPrimary,
                  ),
                ),
              ),
              Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: AppTokens.textSecond,
              ),
              const SizedBox(width: AppTokens.sp4),
              GestureDetector(
                onTap: widget.onDelete,
                child: const Icon(Icons.close,
                    size: 16, color: AppTokens.statusRed),
              ),
            ]),
          ),
        ),

        // ── Expanded form ─────────────────────────────────────────────
        if (_expanded) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppTokens.sp12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _InlineField(
                  label: 'Name *',
                  ctrl: _name,
                  onEdit: _emit,
                  hint: _s.group == StakeholderGroup.regulator
                      ? 'e.g. URSB, URA, Catalyst Fund'
                      : 'Full name or organisation'),
              _InlineField(
                  label: 'Role / Title',
                  ctrl: _role,
                  onEdit: _emit,
                  hint: 'e.g. Lead Investor, Desk Officer'),
              _InlineField(
                  label: 'Engagement Goal',
                  ctrl: _goal,
                  onEdit: _emit,
                  hint:
                      'e.g. Seed funding, Licensing clearance, Pilot partnership'),
              _InlineField(
                  label: 'Contact (email / phone)',
                  ctrl: _contact,
                  onEdit: _emit),
              _InlineField(
                  label: 'Notes', ctrl: _notes, onEdit: _emit, maxLines: 2),
              const SizedBox(height: AppTokens.sp8),

              // Priority selector
              Row(children: [
                const Text('Priority:',
                    style:
                        TextStyle(fontSize: 12, color: AppTokens.textSecond)),
                const SizedBox(width: AppTokens.sp8),
                ...[1, 2, 3].map((p) {
                  final c = switch (p) {
                    1 => AppTokens.statusRed,
                    2 => AppTokens.statusAmber,
                    _ => AppTokens.statusGreen,
                  };
                  final lbl = switch (p) {
                    1 => 'High',
                    2 => 'Medium',
                    _ => 'Low',
                  };
                  final sel = _priority == p;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppTokens.sp6),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _priority = p);
                        _emit();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.sp10,
                            vertical: AppTokens.sp4),
                        decoration: BoxDecoration(
                          color: sel
                              ? c.withValues(alpha: 0.15)
                              : AppTokens.canvas,
                          borderRadius: AppTokens.chip,
                          border: Border.all(color: sel ? c : AppTokens.border),
                        ),
                        child: Text(lbl,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel ? c : AppTokens.textSecond)),
                      ),
                    ),
                  );
                }),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _InlineField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController ctrl;
  final VoidCallback onEdit;
  final int maxLines;

  const _InlineField({
    required this.label,
    required this.ctrl,
    required this.onEdit,
    this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.sp10),
        child: TextFormField(
          controller: ctrl,
          onChanged: (_) => onEdit(),
          maxLines: maxLines,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            isDense: true,
          ),
        ),
      );
}
