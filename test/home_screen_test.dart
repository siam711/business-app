import 'package:business_app/app/app.dart';
import 'package:business_app/core/database/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('বাংলা হোম স্ক্রিন', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [launchCountProvider.overrideWith((ref) async => 3)],
        child: const BusinessApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('স্বাগতম'), findsOneWidget);
    expect(find.textContaining('৩ বার'), findsOneWidget);
  });
}
