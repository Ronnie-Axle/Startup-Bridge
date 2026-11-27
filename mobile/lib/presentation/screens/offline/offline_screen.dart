import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _retrying = false);
    // TODO: check connectivity and pop if online
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.canvas,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.sp32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: AppTokens.statusRedBg,
                    borderRadius: BorderRadius.circular(AppTokens.r24),
                  ),
                  child: const Icon(Icons.wifi_off_rounded,
                      size: 40, color: AppTokens.statusRed),
                ),
                const SizedBox(height: AppTokens.sp24),
                const Text('No Connection',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppTokens.textPrimary)),
                const SizedBox(height: AppTokens.sp12),
                const Text(
                  "We couldn't reach the Startup Bridge server.\n"
                  "You can still view cached data while offline.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14, color: AppTokens.textSecond, height: 1.5),
                ),
                const SizedBox(height: AppTokens.sp32),
                FilledButton.icon(
                  onPressed: _retrying ? null : _retry,
                  icon: _retrying
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.refresh),
                  label:
                      Text(_retrying ? 'Checking…' : 'Retry Connection'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Non-blocking offline banner — drop into any scaffold with a Stack or
/// Column when the backend returns a network error.
class OfflineBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const OfflineBanner({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTokens.statusRedBg,
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp16, vertical: AppTokens.sp8),
      child: Row(children: [
        const Icon(Icons.wifi_off_rounded,
            size: 16, color: AppTokens.statusRed),
        const SizedBox(width: AppTokens.sp8),
        const Expanded(
          child: Text('Backend unreachable — showing cached data',
              style: TextStyle(
                  fontSize: 12,
                  color: AppTokens.statusRed,
                  fontWeight: FontWeight.w500)),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.sp8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: AppTokens.statusRed,
          ),
          child: const Text('Retry', style: TextStyle(fontSize: 12)),
        ),
      ]),
    );
  }
}
