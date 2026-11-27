import 'package:flutter_test/flutter_test.dart';
import 'package:startup_bridge/main.dart';

void main() {
  testWidgets('Startup Bridge opens on the welcome screen', (tester) async {
    await tester.pumpWidget(const StartupBridgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Startup Bridge'), findsOneWidget);
  });
}
