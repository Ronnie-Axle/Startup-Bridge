import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_theme.dart';
import 'package:startup_bridge/presentation/screens/home/home_screen.dart';
import 'package:startup_bridge/presentation/screens/compliance/compliance_dashboard_screen.dart';
import 'package:startup_bridge/presentation/screens/documents/document_upload_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StartupBridgeApp());
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/compliance/:startupId',
      builder: (context, state) => ComplianceDashboardScreen(
        startupId: state.pathParameters['startupId']!,
      ),
    ),
    GoRoute(
      path: '/upload/:startupId',
      builder: (context, state) => DocumentUploadScreen(
        startupId: state.pathParameters['startupId']!,
      ),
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
      darkTheme: AppTheme.dark,
      routerConfig: _router,
    );
  }
}
