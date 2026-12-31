import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_plate/main.dart';

void main() {
  testWidgets('HomePlateApp navigates across all 4 tabs with live data', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: HomePlateApp()));

    // Recipes tab shows seeded dishes.
    expect(find.text('麻婆豆腐 (Mapo Tofu)'), findsOneWidget);
    expect(find.text('Add Dish'), findsOneWidget);

    // Switch to Plan tab and open Events segment.
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled Meals'), findsOneWidget);
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('Weekend Dinner Party'), findsOneWidget);

    // Switch to Shopping tab.
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    expect(find.text('Regenerate'), findsOneWidget);
    expect(find.text('Produce'), findsOneWidget);

    // Switch to Settings tab.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Household size'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
}
