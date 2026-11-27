import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/page_wrapper.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
            _StartupCard(onTap: () => context.go('/profile')),
            const SizedBox(height: AppTokens.sp24),

            // ── Groups ───────────────────────────────────────────────────
            _SectionHeader('Account'),
            _SettingsTile(
              icon: Icons.business_outlined,
              label: 'Startup Profile',
              subtitle: 'Name, sector, stage, description',
              onTap: () => context.go('/profile'),
            ),
            _SettingsTile(
              icon: Icons.notifications_outlined,
              label: 'Notification Preferences',
              subtitle: 'Compliance alerts, investor updates',
              onTap: () {},
            ),

            const SizedBox(height: AppTokens.sp16),
            _SectionHeader('App'),
            _SettingsTile(
              icon: Icons.api_outlined,
              label: 'API & Environment',
              subtitle: ApiConstants.baseUrl,
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.lock_outline,
              label: 'Security & Privacy',
              subtitle: 'Password, 2FA, session management',
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.palette_outlined,
              label: 'Appearance',
              subtitle: 'Theme, accent colour',
              onTap: () {},
            ),

            const SizedBox(height: AppTokens.sp16),
            _SectionHeader('Support'),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.sp4),
              child: OutlinedButton.icon(
                onPressed: () => context.go('/welcome'),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign Out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTokens.statusRed,
                  side: const BorderSide(color: AppTokens.statusRed),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.sp32),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _StartupCard extends StatelessWidget {
  final VoidCallback onTap;
  const _StartupCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.sp16),
        decoration: BoxDecoration(
          color: AppTokens.brand,
          borderRadius: AppTokens.card,
        ),
        child: Row(children: [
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
                const Text('Kampala FinTech Ltd',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
                const SizedBox(height: 2),
                Text('Financial Technology · MVP Stage',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              color: Colors.white, size: 16),
        ]),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(
            left: AppTokens.sp4,
            bottom: AppTokens.sp8,
            top: AppTokens.sp4),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTokens.textSecond,
                letterSpacing: 0.8)),
      );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  const _SettingsTile(
      {required this.icon, required this.label, this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.sp4),
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: AppTokens.sm,
        border: Border.all(color: AppTokens.border),
      ),
      child: ListTile(
        leading: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: AppTokens.tintLight,
            borderRadius: AppTokens.sm,
          ),
          child: Icon(icon, size: 18, color: AppTokens.brand),
        ),
        title: Text(label,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w500)),
        subtitle: subtitle != null
            ? Text(subtitle!,
                style: const TextStyle(
                    fontSize: 12, color: AppTokens.textSecond),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)
            : null,
        trailing: const Icon(Icons.chevron_right,
            size: 18, color: AppTokens.textSecond),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: AppTokens.sm),
      ),
    );
  }
}
