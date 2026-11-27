import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

enum AppRole { founder, investor }

/// Persisted in-memory for the demo session.
/// Replace with SharedPreferences write + Provider/Bloc in production.
AppRole currentRole = AppRole.founder;

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.sp32, vertical: AppTokens.sp24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Brand mark ───────────────────────────────────────
                  Center(
                    child: Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(
                        color: AppTokens.brand,
                        borderRadius: BorderRadius.circular(AppTokens.r16),
                      ),
                      child: const Icon(Icons.rocket_launch,
                          color: Colors.white, size: 34),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sp20),
                  const Text(
                    'Who are you?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTokens.textPrimary),
                  ),
                  const SizedBox(height: AppTokens.sp8),
                  const Text(
                    'Choose your role to explore the right\nStartup Bridge experience.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        color: AppTokens.textSecond,
                        height: 1.5),
                  ),
                  const SizedBox(height: AppTokens.sp40),

                  // ── Founder card ─────────────────────────────────────
                  _RoleCard(
                    icon: Icons.rocket_launch,
                    title: 'Startup Founder',
                    subtitle:
                        'Register your startup, track compliance,\nupload documents, and find investors.',
                    color: AppTokens.brand,
                    onTap: () {
                      currentRole = AppRole.founder;
                      context.go('/');
                    },
                  ),
                  const SizedBox(height: AppTokens.sp16),

                  // ── Investor card ────────────────────────────────────
                  _RoleCard(
                    icon: Icons.business_center,
                    title: 'Investor / Stakeholder',
                    subtitle:
                        'Discover vetted startups, review pitches,\nand initiate connection requests.',
                    color: const Color(0xFF7C3AED),
                    onTap: () {
                      currentRole = AppRole.investor;
                      context.go('/investor/dashboard');
                    },
                  ),
                  const SizedBox(height: AppTokens.sp32),

                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Sign in to an existing account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.sp20),
        decoration: BoxDecoration(
          color: AppTokens.surface,
          borderRadius: AppTokens.card,
          border: Border.all(color: AppTokens.border),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: AppTokens.sm,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(width: AppTokens.sp16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTokens.textPrimary)),
                const SizedBox(height: AppTokens.sp4),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppTokens.textSecond,
                        height: 1.4)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 16, color: color),
        ]),
      ),
    );
  }
}
