import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.brand,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.sp32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 2),

                  // ── Logo mark ───────────────────────────────────────────
                  Center(
                    child: Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppTokens.r24),
                      ),
                      child: const Icon(Icons.rocket_launch,
                          size: 44, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Brand name ──────────────────────────────────────────
                  const Text(
                    'Startup Bridge',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppTokens.sp12),

                  // ── Value proposition ───────────────────────────────────
                  Text(
                    'Startup compliance, regulatory routing\n& investor matching — built for Uganda.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.85),
                      height: 1.5,
                    ),
                  ),

                  const Spacer(flex: 2),

                  // ── CTA buttons ─────────────────────────────────────────
                  FilledButton(
                    onPressed: () => context.go('/register'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTokens.brand,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppTokens.button),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Get Started'),
                  ),
                  const SizedBox(height: AppTokens.sp12),
                  OutlinedButton(
                    onPressed: () => context.go('/login'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5)),
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppTokens.button),
                      textStyle: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Sign In'),
                  ),

                  const SizedBox(height: AppTokens.sp32),

                  // ── Version ─────────────────────────────────────────────
                  Text(
                    'v1.0.0 · Startup Bridge Uganda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  SizedBox(height: wide ? AppTokens.sp48 : AppTokens.sp24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
