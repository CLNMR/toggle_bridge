import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toggle_bridge/app.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: ToggleBridgeApp(),
      ),
    );

    // Verify the app title appears
    expect(find.text('Timer'), findsOneWidget);
  });
}
