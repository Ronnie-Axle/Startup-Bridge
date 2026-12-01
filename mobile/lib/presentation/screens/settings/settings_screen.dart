import 'dart:io' show HttpClient;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';
import 'package:startup_bridge/data/repositories/auth_repository.dart';

// ── Preference keys ───────────────────────────────────────────────────────────
const _kTheme = 'pref_theme'; // 'light' | 'dark' | 'system'
const _kNotifyCompliance = 'pref_notif_compliance';
const _kNotifyInvestor = 'pref_notif_investor';
const _kNotifyDocAnalysis = 'pref_notif_doc_analysis';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.authRepository});

  final AuthRepository? authRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AuthRepository _authRepository =
      widget.authRepository ?? AuthRepository.fromEnv();

  SharedPreferences? _prefs;

  // Local state mirrors prefs
  String _theme = 'system';
  bool _notifyCompliance = true;
  bool _notifyInvestor = true;
  bool _notifyDocAnalysis = true;

  // Account data loaded from the backend
  String? _fullName;
  String? _organisation;
  String _role = '';
  bool _profileLoading = true;

  // Connection test state
  bool _testing = false;
  bool? _connected;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final me = await _authRepository.getMe();
      if (!mounted) return;
      setState(() {
        _fullName = me['full_name'] as String?;
        _organisation = me['organisation'] as String?;
        _role = (me['role'] as String?) ?? '';
        _profileLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  String get _profileTitle {
    if (_profileLoading) return 'Loading…';
    final name = _fullName?.trim() ?? '';
    return name.isEmpty ? 'Your Account' : name;
  }

  String get _profileSubtitle {
    final parts = <String>[];
    final org = _organisation?.trim() ?? '';
    if (org.isNotEmpty) parts.add(org);
    final role = _roleLabel(_role);
    if (role.isNotEmpty) parts.add(role);
    return parts.join(' · ');
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'founder':
        return 'Founder';
      case 'investor':
        return 'Investor';
      case 'admin':
        return 'Admin';
      default:
        return '';
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _authRepository.logout();
    } catch (_) {
      // Best-effort — the local session is discarded regardless.
    }
    if (mounted) context.go('/welcome');
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = p;
      _theme = p.getString(_kTheme) ?? 'system';
      _notifyCompliance = p.getBool(_kNotifyCompliance) ?? true;
      _notifyInvestor = p.getBool(_kNotifyInvestor) ?? true;
      _notifyDocAnalysis = p.getBool(_kNotifyDocAnalysis) ?? true;
    });
  }

  Future<void> _set(String key, Object value) async {
    final p = _prefs ?? await SharedPreferences.getInstance();
    if (value is bool) await p.setBool(key, value);
    if (value is String) await p.setString(key, value);
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _connected = null;
    });
    try {
      // Simple HEAD request to the health endpoint
      // ignore: depend_on_referenced_packages
      final uri =
          Uri.parse(ApiConstants.baseUrl.replaceFirst('/api/v1', '/health'));
      final client = HttpClient();
      final req = await client.headUrl(uri).timeout(const Duration(seconds: 5));
      final resp = await req.close();
      _connected = resp.statusCode == 200;
      client.close();
    } catch (_) {
      _connected = false;
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _clearCache() async {
    final p = _prefs ?? await SharedPreferences.getInstance();
    await p.clear();
    await _loadPrefs();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Local preferences cleared.'),
          backgroundColor: AppTokens.statusGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(title: const Text('Settings')),
      body: PageWrapper(
        pad: true,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppTokens.sp16),
          children: [
            // ── Profile card ─────────────────────────────────────────────
            _ProfileCard(
              title: _profileTitle,
              subtitle: _profileSubtitle,
              onTap: () => context.go('/profile'),
            ),
            const SizedBox(height: AppTokens.sp24),

            // ── Appearance ───────────────────────────────────────────────
            const _SectionHeader('Appearance'),
            _ThemePicker(
              value: _theme,
              onChanged: (v) {
                setState(() => _theme = v);
                _set(_kTheme, v);
              },
            ),
            const SizedBox(height: AppTokens.sp16),

            // ── Notifications ────────────────────────────────────────────
            const _SectionHeader('Notifications & Alerts'),
            _ToggleTile(
              icon: Icons.shield_outlined,
              label: 'Compliance & Regulatory Updates',
              subtitle: 'URSB, URA, NEMA, FIA, BOU, UCC, PPDA, UNBS',
              value: _notifyCompliance,
              onChanged: (v) {
                setState(() => _notifyCompliance = v);
                _set(_kNotifyCompliance, v);
              },
            ),
            _ToggleTile(
              icon: Icons.handshake_outlined,
              label: 'New Investor / Startup Connections',
              subtitle: 'Connection requests and updates',
              value: _notifyInvestor,
              onChanged: (v) {
                setState(() => _notifyInvestor = v);
                _set(_kNotifyInvestor, v);
              },
            ),
            _ToggleTile(
              icon: Icons.smart_toy_outlined,
              label: 'Document Analysis Completed',
              subtitle: 'AI analysis and compliance results',
              value: _notifyDocAnalysis,
              onChanged: (v) {
                setState(() => _notifyDocAnalysis = v);
                _set(_kNotifyDocAnalysis, v);
              },
            ),
            const SizedBox(height: AppTokens.sp16),

            // ── API & Connection ─────────────────────────────────────────
            const _SectionHeader('API & Connection'),
            const _InfoTile(
              icon: Icons.api_outlined,
              label: 'API Base URL',
              value: ApiConstants.baseUrl,
            ),
            const SizedBox(height: AppTokens.sp8),
            _ConnectionTestTile(
              testing: _testing,
              connected: _connected,
              onTest: _testConnection,
            ),
            const SizedBox(height: AppTokens.sp16),

            // ── Account ──────────────────────────────────────────────────
            const _SectionHeader('Account'),
            _SettingsTile(
              icon: Icons.business_outlined,
              label: 'Startup Profile',
              subtitle: 'Edit charter, targets, stakeholders',
              onTap: () => context.go('/profile'),
            ),
            _SettingsTile(
              icon: Icons.swap_horiz_outlined,
              label: 'Switch Role',
              subtitle: 'Toggle between Founder and Investor view',
              onTap: () => context.go('/role-select'),
            ),
            _SettingsTile(
              icon: Icons.delete_sweep_outlined,
              label: 'Clear Local Cache',
              subtitle: 'Reset all saved preferences',
              onTap: _clearCache,
              destructive: true,
            ),
            const SizedBox(height: AppTokens.sp16),

            // ── Support ──────────────────────────────────────────────────
            const _SectionHeader('Support'),
            _SettingsTile(
              icon: Icons.info_outline,
              label: 'About Startup Bridge',
              subtitle: 'v1.0.0 · Built for Uganda',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.help_outline,
              label: 'Help & Documentation',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.bug_report_outlined,
              label: 'Report a Problem',
              onTap: () {},
            ),
            const SizedBox(height: AppTokens.sp16),

            // ── Sign out ─────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign Out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTokens.statusRed,
                side: const BorderSide(color: AppTokens.statusRed),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: AppTokens.sp32),
          ],
        ),
      ),
    );
  }
}

// End of settings_screen.dart

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ProfileCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTokens.sp16),
          decoration: BoxDecoration(
            color: AppTokens.brand,
            borderRadius: AppTokens.card,
          ),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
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
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ]),
        ),
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(
            left: AppTokens.sp4, bottom: AppTokens.sp8, top: AppTokens.sp4),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTokens.textSecond,
                letterSpacing: 0.8)),
      );
}

class _ThemePicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _ThemePicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const options = [
      ('light', Icons.light_mode_outlined, 'Light'),
      ('system', Icons.brightness_auto_outlined, 'System'),
      ('dark', Icons.dark_mode_outlined, 'Dark'),
    ];

    return Container(
      padding: const EdgeInsets.all(AppTokens.sp12),
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: AppTokens.sm,
        border: Border.all(color: AppTokens.border),
      ),
      child: Row(
        children: options.map((opt) {
          final selected = value == opt.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(opt.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: AppTokens.sp4),
                padding: const EdgeInsets.symmetric(vertical: AppTokens.sp10),
                decoration: BoxDecoration(
                  color: selected ? AppTokens.brand : Colors.transparent,
                  borderRadius: AppTokens.sm,
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(opt.$2,
                      size: 20,
                      color: selected ? Colors.white : AppTokens.textSecond),
                  const SizedBox(height: AppTokens.sp4),
                  Text(opt.$3,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              selected ? Colors.white : AppTokens.textSecond)),
                ]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp4),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: Icon(icon, size: 18, color: AppTokens.brand),
          ),
          title: Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: subtitle != null
              ? Text(subtitle!,
                  style: const TextStyle(
                      fontSize: 11, color: AppTokens.textSecond),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)
              : null,
          trailing: Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppTokens.brand,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppTokens.sm),
        ),
      );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp4),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: Icon(icon, size: 18, color: AppTokens.brand),
          ),
          title: Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: SelectableText(value,
              style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: AppTokens.textSecond)),
          shape: RoundedRectangleBorder(borderRadius: AppTokens.sm),
        ),
      );
}

class _ConnectionTestTile extends StatelessWidget {
  final bool testing;
  final bool? connected;
  final VoidCallback onTest;

  const _ConnectionTestTile({
    required this.testing,
    required this.connected,
    required this.onTest,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp16, vertical: AppTokens.sp12),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(
            color: connected == null
                ? AppTokens.border
                : connected!
                    ? AppTokens.statusGreen.withValues(alpha: 0.4)
                    : AppTokens.statusRed.withValues(alpha: 0.4),
          ),
        ),
        child: Row(children: [
          Icon(
            connected == null
                ? Icons.wifi_outlined
                : connected!
                    ? Icons.wifi
                    : Icons.wifi_off_rounded,
            size: 20,
            color: connected == null
                ? AppTokens.textSecond
                : connected!
                    ? AppTokens.statusGreen
                    : AppTokens.statusRed,
          ),
          const SizedBox(width: AppTokens.sp12),
          Expanded(
            child: Text(
              connected == null
                  ? 'Backend not tested'
                  : connected!
                      ? 'Backend reachable ✓'
                      : 'Backend unreachable',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: connected == null
                    ? AppTokens.textPrimary
                    : connected!
                        ? AppTokens.statusGreen
                        : AppTokens.statusRed,
              ),
            ),
          ),
          TextButton(
            onPressed: testing ? null : onTest,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.sp12, vertical: AppTokens.sp8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: testing
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTokens.brand))
                : const Text('Test'),
          ),
        ]),
      );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool destructive;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppTokens.sp4),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.border),
        ),
        child: ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: destructive ? AppTokens.statusRedBg : AppTokens.tintLight,
              borderRadius: AppTokens.sm,
            ),
            child: Icon(icon,
                size: 18,
                color: destructive ? AppTokens.statusRed : AppTokens.brand),
          ),
          title: Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: destructive
                      ? AppTokens.statusRed
                      : AppTokens.textPrimary)),
          subtitle: subtitle != null
              ? Text(subtitle!,
                  style: const TextStyle(
                      fontSize: 12, color: AppTokens.textSecond),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)
              : null,
          trailing: Icon(Icons.chevron_right,
              size: 18,
              color: destructive ? AppTokens.statusRed : AppTokens.textSecond),
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: AppTokens.sm),
        ),
      );
}
