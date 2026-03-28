import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freeform/app.dart';

void main() {
  testWidgets('Smoke test', (WidgetTester tester) async {
    // Build our app under ProviderScope and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: FreeformApp(),
      ),
    );

    // Verify that we are on home screen (placeholder text)
    expect(find.text('Home Screen'), findsOneWidget);
  });
}
