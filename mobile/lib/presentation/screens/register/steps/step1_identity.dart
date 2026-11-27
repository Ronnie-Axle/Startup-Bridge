import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/models/registration_model.dart';
import 'package:startup_bridge/presentation/screens/register/wizard_widgets.dart';

class Step1Identity extends StatefulWidget {
  final StartupCharter charter;
  final ValueChanged<StartupCharter> onChanged;

  const Step1Identity({
    super.key,
    required this.charter,
    required this.onChanged,
  });

  @override
  State<Step1Identity> createState() => _Step1IdentityState();
}

class _Step1IdentityState extends State<Step1Identity> {
  late final _name     = TextEditingController(text: widget.charter.name);
  late final _tagline  = TextEditingController(text: widget.charter.tagline);
  late final _sector   = TextEditingController(text: widget.charter.sector);
  late final _regNum   = TextEditingController(text: widget.charter.registrationNumber ?? '');
  late final _tin      = TextEditingController(text: widget.charter.tinNumber ?? '');
  late final _email    = TextEditingController(text: widget.charter.founderEmail ?? '');

  late StartupStageReg  _stage  = widget.charter.stage;
  late LegalStatus      _legal  = widget.charter.legalStatus;

  void _emit() => widget.onChanged(widget.charter.copyWith(
        name:               _name.text.trim(),
        tagline:            _tagline.text.trim(),
        sector:             _sector.text.trim(),
        stage:              _stage,
        legalStatus:        _legal,
        registrationNumber: _regNum.text.trim().isEmpty ? null : _regNum.text.trim(),
        tinNumber:          _tin.text.trim().isEmpty    ? null : _tin.text.trim(),
        founderEmail:       _email.text.trim().isEmpty  ? null : _email.text.trim(),
      ));

  @override
  void dispose() {
    _name.dispose(); _tagline.dispose(); _sector.dispose();
    _regNum.dispose(); _tin.dispose(); _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showRefNums = _legal == LegalStatus.registeredUrsb ||
        _legal == LegalStatus.tinReady ||
        _legal == LegalStatus.fullyCompliant;

    return ListView(
      padding: const EdgeInsets.all(AppTokens.sp16),
      children: [
        // ── Identity section ────────────────────────────────────────────
        WizardSection(
          icon: Icons.rocket_launch,
          title: 'Startup Identity',
          subtitle: 'What your business is called and what it does',
          children: [
            WizardField(
              label: 'Startup Name *',
              hint: 'e.g. Kampala FinTech Ltd',
              controller: _name,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Name is required' : null,
              suffix: const Icon(Icons.business_outlined, size: 18),
            ),
            WizardField(
              label: 'Tagline / One-liner',
              hint: 'e.g. Mobile-first finance for unbanked Ugandans',
              controller: _tagline,
            ),
            WizardField(
              label: 'Sector / Industry *',
              hint: 'e.g. Financial Technology, AgriTech, HealthTech',
              controller: _sector,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Sector is required' : null,
              suffix: const Icon(Icons.category_outlined, size: 18),
            ),
            const SizedBox(height: AppTokens.sp4),

            // Stage picker
            DropdownButtonFormField<StartupStageReg>(
              value: _stage,
              decoration: const InputDecoration(
                labelText: 'Startup Stage *',
                prefixIcon: Icon(Icons.stairs_outlined, size: 18),
              ),
              items: StartupStageReg.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() => _stage = v!);
                _emit();
              },
            ),
          ],
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── Legal / Registration section ────────────────────────────────
        WizardSection(
          icon: Icons.verified_outlined,
          title: 'Legal & Registration Status',
          subtitle: 'Current registration with URSB and URA',
          children: [
            DropdownButtonFormField<LegalStatus>(
              value: _legal,
              decoration: const InputDecoration(
                labelText: 'Registration Status *',
                prefixIcon: Icon(Icons.shield_outlined, size: 18),
              ),
              items: LegalStatus.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() => _legal = v!);
                _emit();
              },
            ),

            // Show reference number fields only when registered
            if (showRefNums) ...[
              const SizedBox(height: AppTokens.sp12),
              _LegalHintCard(status: _legal),
              const SizedBox(height: AppTokens.sp12),
              WizardField(
                label: 'URSB Registration Number',
                hint: 'e.g. UG-2024-003412',
                controller: _regNum,
                suffix: const Icon(Icons.numbers_outlined, size: 18),
              ),
              WizardField(
                label: 'TIN Number (URA)',
                hint: 'e.g. 1000234567',
                controller: _tin,
                suffix: const Icon(Icons.receipt_long_outlined, size: 18),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTokens.sp16),

        // ── Founder contact ─────────────────────────────────────────────
        WizardSection(
          icon: Icons.person_outline,
          title: 'Founder Contact',
          subtitle: 'Used for compliance notifications and investor outreach',
          children: [
            WizardField(
              label: 'Founder / Contact Email',
              hint: 'e.g. founder@startup.ug',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // optional
                if (!v.contains('@')) return 'Enter a valid email';
                return null;
              },
              suffix: const Icon(Icons.email_outlined, size: 18),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.sp32),
      ],
    );
  }
}

class _LegalHintCard extends StatelessWidget {
  final LegalStatus status;
  const _LegalHintCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon, msg) = switch (status) {
      LegalStatus.registeredUrsb || LegalStatus.fullyCompliant => (
          AppTokens.statusGreen,
          AppTokens.statusGreenBg,
          Icons.check_circle_outline,
          'You are registered with URSB. Add your registration number for faster compliance routing.',
        ),
      LegalStatus.tinReady => (
          AppTokens.statusGreen,
          AppTokens.statusGreenBg,
          Icons.receipt_long_outlined,
          'TIN registered with URA. Add your TIN to auto-link the URA compliance desk.',
        ),
      _ => (
          AppTokens.statusAmber,
          AppTokens.statusAmberBg,
          Icons.info_outline,
          'Not yet registered? We will route you to URSB and URA automatically.',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp12, vertical: AppTokens.sp10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppTokens.sm,
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppTokens.sp8),
        Expanded(
          child: Text(msg,
              style: TextStyle(fontSize: 12, color: color, height: 1.4)),
        ),
      ]),
    );
  }
}
