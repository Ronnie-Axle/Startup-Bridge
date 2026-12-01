import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_theme.dart';
import 'package:startup_bridge/core/widgets/app_shell.dart';

import 'package:startup_bridge/presentation/screens/welcome/welcome_screen.dart';
import 'package:startup_bridge/presentation/screens/auth/login_screen.dart';
import 'package:startup_bridge/presentation/screens/auth/signup_screen.dart';
import 'package:startup_bridge/presentation/screens/home/home_screen.dart';
import 'package:startup_bridge/presentation/screens/documents/documents_library_screen.dart';
import 'package:startup_bridge/presentation/screens/documents/document_upload_screen.dart';
import 'package:startup_bridge/presentation/screens/documents/document_detail_screen.dart';
import 'package:startup_bridge/presentation/screens/compliance/compliance_dashboard_screen.dart';
import 'package:startup_bridge/presentation/screens/compliance/desk_detail_screen.dart';
import 'package:startup_bridge/presentation/screens/investor/investor_matching_screen.dart';
import 'package:startup_bridge/presentation/screens/profile/startup_profile_screen.dart';
import 'package:startup_bridge/presentation/screens/settings/settings_screen.dart';
import 'package:startup_bridge/presentation/screens/offline/offline_screen.dart';
import 'package:startup_bridge/presentation/screens/register/register_wizard_screen.dart';
import 'package:startup_bridge/presentation/screens/role_select/role_select_screen.dart';
import 'package:startup_bridge/presentation/screens/investor/investor_dashboard_screen.dart';
import 'package:startup_bridge/presentation/screens/startups/startup_detail_screen.dart';
import 'package:startup_bridge/presentation/screens/investor/connection_request_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StartupBridgeApp());
}

final _router = GoRouter(
  initialLocation: '/welcome',
  routes: [
    // ── Pre-auth / role screens (no shell) ──────────────────────────────────
    GoRoute(path: '/welcome',  builder: (_, __) => const WelcomeScreen()),
    GoRoute(path: '/login',    builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/signup',   builder: (_, __) => const SignupScreen()),
    GoRoute(path: '/offline',  builder: (_, __) => const OfflineScreen()),
    GoRoute(path: '/register',           builder: (_, __) => const RegisterWizardScreen()),
    GoRoute(path: '/startup/onboarding', builder: (_, __) => const RegisterWizardScreen()),
    GoRoute(path: '/role-select',        builder: (_, __) => const RoleSelectScreen()),

    // ── Investor portal (own shell-free experience) ──────────────────────────
    GoRoute(
      path: '/investor/dashboard',
      builder: (_, __) => const InvestorDashboardScreen(),
    ),
    GoRoute(
      path: '/startups/:id',
      builder: (_, s) => StartupDetailScreen(
          startupId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/startups/:id/connect',
      builder: (_, s) => ConnectionRequestScreen(
          startupId: s.pathParameters['id']!),
    ),

    // ── Authenticated shell ──────────────────────────────────────────────────
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) => HomeScreen(
            startupId:
                state.uri.queryParameters['startupId'] ?? 'demo-startup',
          ),
        ),
        GoRoute(
          path: '/docs',
          builder: (_, s) => DocumentsLibraryScreen(
              startupId: s.uri.queryParameters['startupId'] ?? 'demo-startup'),
          routes: [
            GoRoute(
              path: 'upload/:startupId',
              builder: (_, s) => DocumentUploadScreen(
                  startupId: s.pathParameters['startupId']!),
            ),
            GoRoute(
              path: 'detail/:documentId',
              builder: (_, s) => DocumentDetailScreen(
                  documentId: s.pathParameters['documentId']!),
            ),
          ],
        ),
        GoRoute(
          path: '/compliance',
          builder: (_, s) => ComplianceDashboardScreen(
              startupId: s.uri.queryParameters['startupId'] ?? 'demo-startup'),
          routes: [
            GoRoute(
              path: 'desk/:code',
              builder: (_, s) => DeskDetailScreen(
                deskCode: s.pathParameters['code']!,
                startupId: s.uri.queryParameters['startupId'] ?? 'demo-startup',
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/investors',
          builder: (_, s) => InvestorMatchingScreen(
              startupId: s.uri.queryParameters['startupId'] ?? 'demo-startup'),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, __) => const StartupProfileScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, __) => const SettingsScreen(),
        ),
      ],
    ),
  ],
);

class StartupBridgeApp extends StatelessWidget {
  const StartupBridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Startup Bridge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // The app is designed around a single light palette; screens hard-code
      // light surfaces, so honouring the OS dark mode made text render light
      // on light backgrounds (unreadable) and turned the nav bars navy.
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}
