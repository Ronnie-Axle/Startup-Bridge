import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/data/repositories/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  final AuthRepository? authRepository;

  const LoginScreen({super.key, this.authRepository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _remember = false;
  bool _loading = false;
  String? _error;
  late final AuthRepository _authRepository;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepository.fromEnv();
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _authRepository.login(email: _email.text, password: _pass.text);
      if (mounted) context.go('/');
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to sign in. Check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
              horizontal: wide ? AppTokens.sp48 : AppTokens.sp24,
              vertical: AppTokens.sp32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Logo + heading ─────────────────────────────────────
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTokens.brand,
                        borderRadius: AppTokens.sm,
                      ),
                      child: const Icon(Icons.rocket_launch,
                          color: Colors.white, size: 30),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sp20),
                  Text('Welcome back',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppTokens.sp8),
                  Text('Sign in to Startup Bridge',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: AppTokens.textSecond)),
                  const SizedBox(height: AppTokens.sp32),

                  // ── Error banner ───────────────────────────────────────
                  if (_error != null) ...[
                    _ErrorBanner(message: _error!),
                    const SizedBox(height: AppTokens.sp16),
                  ],

                  // ── Fields ────────────────────────────────────────────
                  TextFormField(
                    controller: _email,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.email_outlined, size: 20),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: AppTokens.sp16),
                  TextFormField(
                    controller: _pass,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.length < 6 ? 'Min 6 characters' : null,
                  ),
                  const SizedBox(height: AppTokens.sp12),

                  // ── Remember + Forgot ──────────────────────────────────
                  Row(children: [
                    Checkbox(
                      value: _remember,
                      activeColor: AppTokens.brand,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    const Text('Remember me', style: TextStyle(fontSize: 13)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: const Text('Forgot password?',
                          style: TextStyle(fontSize: 13)),
                    ),
                  ]),
                  const SizedBox(height: AppTokens.sp24),

                  // ── Primary CTA ────────────────────────────────────────
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Sign In'),
                  ),
                  const SizedBox(height: AppTokens.sp16),

                  // ── Divider ────────────────────────────────────────────
                  const Row(children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppTokens.sp12),
                      child: const Text('or continue with',
                          style: const TextStyle(
                              fontSize: 12, color: AppTokens.textSecond)),
                    ),
                    Expanded(child: Divider()),
                  ]),
                  const SizedBox(height: AppTokens.sp16),

                  // ── SSO row ────────────────────────────────────────────
                  _SsoButton(
                    label: 'Continue with Google',
                    icon: Icons.g_mobiledata_rounded,
                    onTap: () {},
                  ),
                  const SizedBox(height: AppTokens.sp32),

                  // ── Sign up switch ─────────────────────────────────────
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text("Don't have an account? ",
                        style: TextStyle(fontSize: 14)),
                    TextButton(
                      onPressed: () => context.go('/signup'),
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: const Text('Sign up',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.sp16, vertical: AppTokens.sp12),
        decoration: BoxDecoration(
          color: AppTokens.statusRedBg,
          borderRadius: AppTokens.sm,
          border: Border.all(color: AppTokens.statusRed.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline, color: AppTokens.statusRed, size: 18),
          const SizedBox(width: AppTokens.sp8),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: AppTokens.statusRed, fontSize: 13))),
        ]),
      );
}

class _SsoButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _SsoButton(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 22),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTokens.textPrimary,
          side: const BorderSide(color: AppTokens.border),
        ),
      );
}
