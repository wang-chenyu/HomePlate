import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_plate/main.dart';

void main() {
  testWidgets('HomePlateApp navigates across all 4 tabs with live data', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: HomePlateApp()));

    // Recipes tab shows seeded large-photo dish cards.
    expect(find.text('Tomato Egg Soup (西红柿蛋汤)'), findsOneWidget);
    expect(find.text('Add Dish'), findsOneWidget);

    // Cycle through all 3 display modes: large cards -> 2-column grid -> list -> large cards.
    await tester.tap(find.byTooltip('Switch to 2-column grid'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to list view'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to list view'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to large cards'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to large cards'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to 2-column grid'), findsOneWidget);

    // Switch to Plan tab and open Events segment.
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled Meals'), findsOneWidget);
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('New Event'), findsOneWidget);
    expect(find.text('Upcoming Events'), findsOneWidget);
    expect(find.text('Weekend Dinner Party'), findsOneWidget);
    expect(find.text('Past Events (History)'), findsOneWidget);

    // Tap an event summary card to open Event Detail and see its full dish list.
    await tester.tap(find.text('Weekend Dinner Party'));
    await tester.pumpAndSettle();
    expect(find.text('Menu (5 dishes)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Switch to Shopping tab.
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    expect(find.text('Regenerate'), findsOneWidget);
    expect(find.text('Produce'), findsOneWidget);

    // Switch to Settings tab.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Household size'), findsOneWidget);
    expect(find.text('3'), findsNWidgets(2)); // household size + 3 hosted events
    expect(find.text('Manage tags'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage tags'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Tags'), findsOneWidget);
    expect(find.text('#quick'), findsOneWidget);
  });
}
