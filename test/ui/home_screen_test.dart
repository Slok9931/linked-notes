import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/ui/widgets/note_editor.dart';
import 'package:material_ui/material_ui.dart';

// ignore: always_use_package_imports
import 'test_app.dart';

void main() {
  testWidgets('empty state invites the first note', (tester) async {
    await pumpApp(tester);
    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('Create your first note'), findsOneWidget);
  });

  testWidgets('lists notes with pinned ones first', (tester) async {
    final env = await pumpApp(
      tester,
      notes: [
        makeNote('a', 'Alpha', 'first', minute: 3),
        makeNote('b', 'Beta', 'second', minute: 1),
      ],
    );
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);

    await tester.runAsync(() => env.notes.togglePin('b'));
    await tester.pump();
    final alpha = tester.getTopLeft(find.text('Alpha')).dy;
    final beta = tester.getTopLeft(find.text('Beta')).dy;
    expect(beta, lessThan(alpha));
  });

  testWidgets('the new note button creates a note and opens the editor', (
    tester,
  ) async {
    final env = await pumpApp(tester);
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    expect(env.notes.noteCount, 1);
    expect(find.byType(NoteEditor), findsOneWidget);
  });

  testWidgets('tapping a note opens it in the reader', (tester) async {
    await pumpApp(tester, notes: [makeNote('a', 'Alpha', 'Body text here')]);
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Body text here', findRichText: true), findsOneWidget);
    expect(find.text('Linked mentions (0)'), findsOneWidget);
  });

  testWidgets('theme can be switched from the menu', (tester) async {
    final env = await pumpApp(tester);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Theme: dark'),
    );
    await tester.pumpAndSettle();
    expect(env.settings.theme, ThemeChoice.dark);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('quick switcher fuzzy-filters notes and opens the pick', (
    tester,
  ) async {
    await pumpApp(
      tester,
      notes: [
        makeNote('a', 'Graph Theory', 'x'),
        makeNote('b', 'Grocery list', 'y'),
      ],
    );
    await tester.tap(find.byIcon(Icons.bolt));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'gth');
    await tester.pumpAndSettle();
    // The home list stays visible behind the dialog, so look inside it.
    Finder inDialog(String title) => find.descendant(
      of: find.byType(Dialog),
      matching: find.text(title, findRichText: true),
    );
    expect(inDialog('Grocery list'), findsNothing);
    expect(inDialog('Graph Theory'), findsOneWidget);
    await tester.tap(inDialog('Graph Theory'));
    await tester.pumpAndSettle();
    expect(find.text('x', findRichText: true), findsOneWidget);
  });
}
