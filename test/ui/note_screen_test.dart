import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: always_use_package_imports
import 'test_app.dart';

void main() {
  testWidgets('shows linked and unlinked mentions as backlinks', (
    tester,
  ) async {
    await pumpApp(
      tester,
      notes: [
        makeNote('t', 'Target', 'the target note', minute: 1),
        makeNote('l', 'Linker', 'points to [[Target]]', minute: 2),
        makeNote('u', 'Mentioner', 'talks about target plainly', minute: 3),
      ],
    );
    await tester.tap(find.text('Target'));
    await tester.pumpAndSettle();
    expect(find.text('Linked mentions (1)'), findsOneWidget);
    expect(find.text('Unlinked mentions (1)'), findsOneWidget);
    expect(find.text('Linker'), findsWidgets);
  });

  testWidgets('unresolved links can be created with one tap', (tester) async {
    final env = await pumpApp(
      tester,
      notes: [makeNote('a', 'Alpha', '[[Ghost]]')],
    );
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Unresolved links (1)'), findsOneWidget);
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(env.notes.links.resolve('Ghost'), isNotNull);
  });

  testWidgets('editing autosaves after a short pause', (tester) async {
    final env = await pumpApp(tester, notes: [makeNote('a', 'Alpha', 'old')]);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'new text with [[Beta]]');
    await tester.pump(const Duration(milliseconds: 700));
    expect(env.notes.byId('a')!.body, 'new text with [[Beta]]');
  });

  testWidgets('undo and redo buttons restore editor text', (tester) async {
    await pumpApp(tester, notes: [makeNote('a', 'Alpha', 'start')]);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'start plus more');
    await tester.pump();

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(find.text('start'), findsOneWidget);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
    expect(find.text('start plus more'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('toolbar bold wraps the selection', (tester) async {
    await pumpApp(tester, notes: [makeNote('a', 'Alpha', 'word')]);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    tester.widget<TextField>(field).controller!.selection = const TextSelection(
      baseOffset: 0,
      extentOffset: 4,
    );
    await tester.tap(find.byTooltip('Bold'));
    await tester.pump();
    expect(find.text('**word**'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('delete asks for confirmation and removes the note', (
    tester,
  ) async {
    final env = await pumpApp(tester, notes: [makeNote('a', 'Alpha', 'x')]);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<Object?>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(env.notes.noteCount, 0);
    expect(find.text('No notes yet'), findsOneWidget);
  });
}
