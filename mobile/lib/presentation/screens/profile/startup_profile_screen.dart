import 'package:flutter/material.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/models/startup_model.dart';

class StartupProfileScreen extends StatefulWidget {
  const StartupProfileScreen({super.key});

  @override
  State<StartupProfileScreen> createState() => _StartupProfileScreenState();
}

class _StartupProfileScreenState extends State<StartupProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _editing = false;
  bool _saved   = false;

  // Form fields — pre-populated with demo values
  late final _name        = TextEditingController(text: 'Kampala FinTech Ltd');
  late final _sector      = TextEditingController(text: 'Financial Technology');
  late final _description = TextEditingController(
      text: 'A mobile-first financial platform serving unbanked Ugandans '
            'through USSD, mobile money APIs, and micro-lending.');
  late final _website     = TextEditingController(text: 'https://kft.ug');
  late final _district    = TextEditingController(text: 'Kampala');
  StartupStage _stage = StartupStage.mvp;

  @override
  void dispose() {
    _name.dispose();
    _sector.dispose();
    _description.dispose();
    _website.dispose();
    _district.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    // TODO: call backend PATCH /startups/{id}
    setState(() {
      _editing = false;
      _saved   = true;
    });
    Future.delayed(const Duration(seconds: 3),
        () { if (mounted) setState(() => _saved = false); });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs    = theme.colorScheme;
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Startup Profile'),
        actions: [
          _editing
              ? TextButton(onPressed: _save, child: const Text('Save'))
              : IconButton(
                  tooltip: 'Edit profile',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => setState(() => _editing = true),
                ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
          vertical: AppTokens.sp16,
        ),
        children: [
          // ── Save confirmation ────────────────────────────────────────
          if (_saved)
            Card(
              color: AppTokens.statusCompliant.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.sp16, vertical: AppTokens.sp12),
                child: Row(children: [
                  const Icon(Icons.check_circle, color: AppTokens.statusCompliant),
                  const SizedBox(width: AppTokens.sp8),
                  const Text('Profile saved',
                      style: TextStyle(color: AppTokens.statusCompliant,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
            ),

          if (_saved) const SizedBox(height: AppTokens.sp16),

          // ── Avatar + name header ─────────────────────────────────────
          Center(
            child: Column(children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: cs.primaryContainer,
                child: Icon(Icons.rocket_launch,
                    size: 36, color: cs.onPrimaryContainer),
              ),
              const SizedBox(height: AppTokens.sp8),
              Text(_name.text,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              Text('Uganda · ${_stage.name.toUpperCase()}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: cs.onSurfaceVariant)),
            ]),
          ),
          const SizedBox(height: AppTokens.sp24),

          // ── Profile form ─────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Form(
                key: _formKey,
                child: Column(children: [
                  _Field(
                    label: 'Company Name',
                    controller: _name,
                    enabled: _editing,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  _Field(
                    label: 'Sector',
                    controller: _sector,
                    enabled: _editing,
                  ),
                  _Field(
                    label: 'Website',
                    controller: _website,
                    enabled: _editing,
                    keyboardType: TextInputType.url,
                  ),
                  _Field(
                    label: 'District',
                    controller: _district,
                    enabled: _editing,
                  ),

                  // Stage picker
                  const SizedBox(height: AppTokens.sp8),
                  DropdownButtonFormField<StartupStage>(
                    initialValue: _stage,
                    decoration: const InputDecoration(labelText: 'Stage'),
                    items: StartupStage.values
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.name.toUpperCase()),
                            ))
                        .toList(),
                    onChanged: _editing
                        ? (v) => setState(() => _stage = v!)
                        : null,
                  ),
                  const SizedBox(height: AppTokens.sp8),

                  _Field(
                    label: 'Description',
                    controller: _description,
                    enabled: _editing,
                    maxLines: 4,
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp24),

          // ── Environment / API config ─────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Environment',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: AppTokens.sp12),
                  _EnvRow('API Base URL', ApiConstants.baseUrl),
                  _EnvRow('Version', '1.0.0+1'),
                  _EnvRow('Build', 'debug'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sp24),

          // ── Danger zone ──────────────────────────────────────────────
          Card(
            shape: RoundedRectangleBorder(
              side: BorderSide(color: cs.error.withValues(alpha: 0.4)),
              borderRadius: AppTokens.card,
            ),
            child: ListTile(
              leading: Icon(Icons.logout, color: cs.error),
              title: Text('Sign Out',
                  style: TextStyle(color: cs.error, fontWeight: FontWeight.w600)),
              onTap: () {}, // TODO: clear tokens, go to /login
            ),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _Field({
    required this.label,
    required this.controller,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.sp12),
        child: TextFormField(
          controller: controller,
          enabled: enabled,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(labelText: label),
        ),
      );
}

class _EnvRow extends StatelessWidget {
  final String envKey;
  final String value;
  const _EnvRow(this.envKey, this.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.sp8),
      child: Row(children: [
        SizedBox(
          width: 110,
          child: Text(envKey,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ),
        Expanded(
          child: SelectableText(value,
              style: const TextStyle(
                  fontSize: 12, fontFamily: 'monospace')),
        ),
      ]),
    );
  }
}
