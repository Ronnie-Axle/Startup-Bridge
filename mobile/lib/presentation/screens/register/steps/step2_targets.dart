import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/models/registration_model.dart';
import 'package:startup_bridge/presentation/screens/register/wizard_widgets.dart';
import 'package:uuid/uuid.dart';

class Step2Targets extends StatefulWidget {
  final StartupCharter charter;
  final ValueChanged<StartupCharter> onChanged;

  const Step2Targets({
    super.key,
    required this.charter,
    required this.onChanged,
  });

  @override
  State<Step2Targets> createState() => _Step2TargetsState();
}

class _Step2TargetsState extends State<Step2Targets> {
  late List<KpiTarget>    _kpis  = List.from(widget.charter.kpiTargets);
  late List<StrategicGoal> _goals = List.from(widget.charter.goals);

  static const _uuid = Uuid();

  void _emit() => widget.onChanged(
      widget.charter.copyWith(kpiTargets: _kpis, goals: _goals));

  // ── KPI helpers ─────────────────────────────────────────────────────────

  void _addKpi() {
    setState(() => _kpis.add(KpiTarget(
          id: _uuid.v4(),
          name: '',
          value: 0,
          unit: KpiUnit.usd,
        )));
    _emit();
  }

  void _updateKpi(int i, KpiTarget updated) {
    setState(() => _kpis[i] = updated);
    _emit();
  }

  void _removeKpi(int i) {
    setState(() => _kpis.removeAt(i));
    _emit();
  }

  // ── Goal helpers ─────────────────────────────────────────────────────────

  void _addGoal(GoalHorizon horizon) {
    setState(() => _goals.add(StrategicGoal(
          id: _uuid.v4(),
          title: '',
          horizon: horizon,
        )));
    _emit();
  }

  void _updateGoal(int i, StrategicGoal updated) {
    setState(() => _goals[i] = updated);
    _emit();
  }

  void _removeGoal(int i) {
    setState(() => _goals.removeAt(i));
    _emit();
  }

  void _toggleGoal(int i) {
    setState(() => _goals[i] =
        _goals[i].copyWith(achieved: !_goals[i].achieved));
    _emit();
  }

  List<StrategicGoal> _byHorizon(GoalHorizon h) =>
      _goals.where((g) => g.horizon == h).toList();

  int _indexOf(StrategicGoal goal) => _goals.indexOf(goal);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        // ── KPI Targets ────────────────────────────────────────────────
        WizardSection(
          icon: Icons.flag_outlined,
          title: 'Primary Targets & KPIs',
          subtitle: 'Measurable milestones you are aiming for',
          children: [
            if (_kpis.isEmpty)
              _EmptyHint(
                message: 'No KPIs added yet. Tap + to add your first target.',
                icon: Icons.flag_outlined,
              ),
            ..._kpis.asMap().entries.map((e) =>
                _KpiCard(
                  index: e.key,
                  kpi: e.value,
                  onChanged: (v) => _updateKpi(e.key, v),
                  onDelete: () => _removeKpi(e.key),
                )),
            const SizedBox(height: AppTokens.sp8),
            OutlinedButton.icon(
              onPressed: _addKpi,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add KPI Target'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── Short-term milestones ──────────────────────────────────────
        WizardSection(
          icon: Icons.directions_run,
          title: '3–6 Month Milestones',
          subtitle: 'Near-term operational objectives',
          children: [
            if (_byHorizon(GoalHorizon.shortTerm).isEmpty)
              _EmptyHint(
                message: 'Add what you plan to achieve in the next 3–6 months.',
                icon: Icons.directions_run,
              ),
            ..._byHorizon(GoalHorizon.shortTerm).map((g) {
              final i = _indexOf(g);
              return _GoalCard(
                goal: g,
                onChanged: (v) => _updateGoal(i, v),
                onDelete: () => _removeGoal(i),
                onToggle: () => _toggleGoal(i),
              );
            }),
            const SizedBox(height: AppTokens.sp8),
            OutlinedButton.icon(
              onPressed: () => _addGoal(GoalHorizon.shortTerm),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Short-term Milestone'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── 12-month objectives ────────────────────────────────────────
        WizardSection(
          icon: Icons.calendar_month_outlined,
          title: '12-Month Objectives',
          subtitle: 'Strategic annual goals',
          children: [
            if (_byHorizon(GoalHorizon.annual).isEmpty)
              _EmptyHint(
                message: 'What do you want to achieve by end of the year?',
                icon: Icons.calendar_month_outlined,
              ),
            ..._byHorizon(GoalHorizon.annual).map((g) {
              final i = _indexOf(g);
              return _GoalCard(
                goal: g,
                onChanged: (v) => _updateGoal(i, v),
                onDelete: () => _removeGoal(i),
                onToggle: () => _toggleGoal(i),
              );
            }),
            const SizedBox(height: AppTokens.sp8),
            OutlinedButton.icon(
              onPressed: () => _addGoal(GoalHorizon.annual),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add 12-Month Objective'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }
}

// ── KPI card ──────────────────────────────────────────────────────────────────

class _KpiCard extends StatefulWidget {
  final int index;
  final KpiTarget kpi;
  final ValueChanged<KpiTarget> onChanged;
  final VoidCallback onDelete;

  const _KpiCard({
    required this.index,
    required this.kpi,
    required this.onChanged,
    required this.onDelete,
  });

  @override
  State<_KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<_KpiCard> {
  late final _name  = TextEditingController(text: widget.kpi.name);
  late final _value = TextEditingController(
      text: widget.kpi.value > 0 ? widget.kpi.value.toString() : '');
  late KpiUnit    _unit = widget.kpi.unit;
  late DateTime?  _date = widget.kpi.targetDate;

  void _emit() => widget.onChanged(widget.kpi.copyWith(
        name: _name.text.trim(),
        value: double.tryParse(_value.text) ?? 0,
        unit: _unit,
        targetDate: _date,
      ));

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.sp12),
      padding: const EdgeInsets.all(AppTokens.sp12),
      decoration: BoxDecoration(
        color: AppTokens.tintLight,
        borderRadius: AppTokens.sm,
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        Row(children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
                color: AppTokens.brand, borderRadius: AppTokens.chip),
            child: Center(
              child: Text('${widget.index + 1}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: AppTokens.sp8),
          const Text('KPI Target',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppTokens.brand)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppTokens.statusRed,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'Remove',
            onPressed: widget.onDelete,
          ),
        ]),
        const SizedBox(height: AppTokens.sp10),

        // Name field
        TextFormField(
          controller: _name,
          onChanged: (_) => _emit(),
          decoration: const InputDecoration(
            labelText: 'Target Name *',
            hintText: 'e.g. Monthly Revenue Target',
            isDense: true,
          ),
        ),
        const SizedBox(height: AppTokens.sp10),

        // Value + Unit row
        Row(children: [
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: _value,
              onChanged: (_) => _emit(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))
              ],
              decoration: const InputDecoration(
                labelText: 'Value *',
                hintText: '0',
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.sp10),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<KpiUnit>(
              value: _unit,
              decoration: const InputDecoration(
                  labelText: 'Unit', isDense: true),
              items: KpiUnit.values
                  .map((u) => DropdownMenuItem(
                        value: u,
                        child: Text(u.label,
                            style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() => _unit = v!);
                _emit();
              },
            ),
          ),
        ]),
        const SizedBox(height: AppTokens.sp10),

        // Target date
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _date ?? DateTime.now().add(const Duration(days: 90)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 1825)),
            );
            if (picked != null) {
              setState(() => _date = picked);
              _emit();
            }
          },
          borderRadius: AppTokens.sm,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
            decoration: BoxDecoration(
              border: Border.all(color: AppTokens.border),
              borderRadius: AppTokens.sm,
              color: AppTokens.surface,
            ),
            child: Row(children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 16, color: AppTokens.textSecond),
              const SizedBox(width: AppTokens.sp8),
              Text(
                _date == null
                    ? 'Set target date (optional)'
                    : 'By ${_date!.day}/${_date!.month}/${_date!.year}',
                style: TextStyle(
                  fontSize: 13,
                  color: _date == null
                      ? AppTokens.textDisabled
                      : AppTokens.textPrimary,
                ),
              ),
              if (_date != null) ...[
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() => _date = null);
                    _emit();
                  },
                  child: const Icon(Icons.close, size: 14,
                      color: AppTokens.textSecond),
                ),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

// ── Goal card ─────────────────────────────────────────────────────────────────

class _GoalCard extends StatefulWidget {
  final StrategicGoal goal;
  final ValueChanged<StrategicGoal> onChanged;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const _GoalCard({
    required this.goal,
    required this.onChanged,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  late final _title = TextEditingController(text: widget.goal.title);
  late final _desc  = TextEditingController(text: widget.goal.description ?? '');

  void _emit() => widget.onChanged(widget.goal.copyWith(
        title: _title.text.trim(),
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      ));

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final achieved = widget.goal.achieved;
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.sp10),
      padding: const EdgeInsets.all(AppTokens.sp12),
      decoration: BoxDecoration(
        color: achieved
            ? AppTokens.statusGreenBg
            : AppTokens.surface,
        borderRadius: AppTokens.sm,
        border: Border.all(
          color: achieved ? AppTokens.statusGreen.withValues(alpha: 0.4) : AppTokens.border,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
            onTap: widget.onToggle,
            child: Icon(
              achieved
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              size: 20,
              color: achieved ? AppTokens.statusGreen : AppTokens.textSecond,
            ),
          ),
          const SizedBox(width: AppTokens.sp8),
          Expanded(
            child: TextFormField(
              controller: _title,
              onChanged: (_) => _emit(),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                decoration: achieved ? TextDecoration.lineThrough : null,
                color: achieved
                    ? AppTokens.textSecond
                    : AppTokens.textPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Goal title…',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            color: AppTokens.textSecond,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: widget.onDelete,
          ),
        ]),
        const SizedBox(height: AppTokens.sp6),
        TextFormField(
          controller: _desc,
          onChanged: (_) => _emit(),
          maxLines: 2,
          style: const TextStyle(fontSize: 12, color: AppTokens.textSecond),
          decoration: const InputDecoration(
            hintText: 'Optional description…',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ]),
    );
  }
}

// ── Empty hint ────────────────────────────────────────────────────────────────

class _EmptyHint extends StatelessWidget {
  final String message;
  final IconData icon;
  const _EmptyHint({required this.message, required this.icon});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.sp12),
        child: Row(children: [
          Icon(icon, size: 18, color: AppTokens.textDisabled),
          const SizedBox(width: AppTokens.sp8),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    fontSize: 13, color: AppTokens.textSecond)),
          ),
        ]),
      );
}
