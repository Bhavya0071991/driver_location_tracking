import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:driver_location_tracking/main.dart';

void main() {
  testWidgets('Driver Location Tracker splash screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: DriverLocationApp(),
      ),
    );

    // Verify initial splash screen branding title & loading state
    expect(find.text('Driver Location Tracker'), findsOneWidget);
    expect(find.text('Offline-First GPS & Auto-Sync Engine'), findsOneWidget);
    expect(find.text('Initializing Location Engine...'), findsOneWidget);
  });
}
