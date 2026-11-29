import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/ui/graph/graph_view.dart';
import 'package:material_ui/material_ui.dart';

// ignore: always_use_package_imports
import 'test_app.dart';

void main() {
  testWidgets('empty graph shows a hint', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Graph view'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing to show yet'), findsOneWidget);
    expect(find.byType(GraphView), findsNothing);
  });

  testWidgets('global graph renders and zoom buttons work', (tester) async {
    await pumpApp(
      tester,
      notes: [
        makeNote('a', 'Alpha', '[[Beta]]'),
        makeNote('b', 'Beta', '[[Gamma]]'),
        makeNote('c', 'Gamma', ''),
      ],
    );
    await tester.tap(find.byTooltip('Graph view'));
    await tester.pump();
    // Let the page transition finish so the zoom buttons are on screen.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GraphView), findsOneWidget);
    expect(find.text('Global'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pump();
    await tester.tap(find.byTooltip('Fit to screen'));
    await tester.pump();
    expect(find.byType(GraphView), findsOneWidget);
  });

  testWidgets('local graph from a note shows depth control', (tester) async {
    await pumpApp(
      tester,
      notes: [makeNote('a', 'Alpha', '[[Beta]]'), makeNote('b', 'Beta', '')],
    );
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Local graph'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Local graph'), findsWidgets);
    expect(find.text('Depth 2'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });
}
