import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_plate/main.dart';

void main() {
  testWidgets('HomePlateApp navigates across all 4 tabs with live data', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: HomePlateApp()));

    // Recipes tab shows seeded dishes and app-bar Add Dish button.
    expect(find.text('Tomato Egg Soup (西红柿蛋汤)'), findsOneWidget);
    expect(find.byTooltip('Add Dish'), findsOneWidget);

    // Toggle between 2-column grid (default) and compact list view.
    expect(find.byTooltip('Switch to list view'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to list view'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to grid view'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to grid view'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to list view'), findsOneWidget);

    // Switch to Plan tab and open Events segment.
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled Meals (2)'), findsOneWidget);
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('New Event'), findsOneWidget);
    expect(find.text('Upcoming Events (1)'), findsOneWidget);
    expect(find.text('Weekend Dinner Party'), findsOneWidget);
    expect(find.text('Past Events (2)'), findsOneWidget);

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
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Manage tags'), findsOneWidget);
    await tester.tap(find.text('Manage tags'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Tags'), findsOneWidget);
    expect(find.text('#quick'), findsOneWidget);
  });
}
