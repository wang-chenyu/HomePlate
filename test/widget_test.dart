import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_plate/main.dart';

void main() {
  testWidgets('HomePlateApp shows the 4 main navigation tabs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HomePlateApp()));

    expect(find.text('Recipes'), findsWidgets);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly meals and hosted events.'), findsOneWidget);
  });
}
