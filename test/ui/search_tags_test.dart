import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// ignore: always_use_package_imports
import 'test_app.dart';

void main() {
  testWidgets('search ranks results and filters by tag', (tester) async {
    await pumpApp(
      tester,
      notes: [
        makeNote('a', 'Flutter basics', 'widgets #dev', minute: 1),
        makeNote('b', 'Shopping', 'buy flutter stickers', minute: 2),
      ],
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'flutter');
    await tester.pumpAndSettle();
    expect(find.text('Flutter basics', findRichText: true), findsOneWidget);
    expect(find.text('Shopping', findRichText: true), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '#dev'));
    await tester.pumpAndSettle();
    expect(find.text('Shopping', findRichText: true), findsNothing);
    expect(find.text('Flutter basics', findRichText: true), findsOneWidget);
  });

  testWidgets('tags screen nests tags and opens a filtered search', (
    tester,
  ) async {
    await pumpApp(
      tester,
      notes: [
        makeNote('a', 'One', 'x #project/app'),
        makeNote('b', 'Two', 'y #project/web'),
      ],
    );
    await tester.tap(find.byIcon(Icons.tag));
    await tester.pumpAndSettle();
    expect(find.text('project'), findsOneWidget);
    await tester.tap(find.text('project'));
    await tester.pumpAndSettle();
    expect(find.text('app'), findsOneWidget);
    expect(find.text('web'), findsOneWidget);
    await tester.tap(find.text('app'));
    await tester.pumpAndSettle();
    expect(find.text('One', findRichText: true), findsOneWidget);
    expect(find.text('Two', findRichText: true), findsNothing);
  });
}
