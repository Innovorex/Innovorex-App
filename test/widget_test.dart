import 'package:flutter_test/flutter_test.dart';
import 'package:innovorex_ai/main.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const InnovorexAIApp());
    
    // Wait for the splash screen to appear
    await tester.pump();
    
    // Verify the app loads without errors
    expect(find.byType(InnovorexAIApp), findsOneWidget);
  });
}