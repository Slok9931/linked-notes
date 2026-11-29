import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/ui/theme/app_theme.dart';
import 'package:linked_notes/ui/widgets/markdown_view.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpMarkdown(
  WidgetTester tester,
  String source, {
  bool Function(String)? isResolved,
  void Function(String)? onOpenLink,
  void Function(int)? onToggleTask,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownView(
            source: source,
            isResolved: isResolved ?? (_) => true,
            onOpenLink: onOpenLink ?? (_) {},
            onToggleTask: onToggleTask,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders headings, paragraphs, quotes and code', (tester) async {
    await pumpMarkdown(
      tester,
      '# Title\n\nSome **bold** text\n\n> quoted\n\n```\nlet x = 1;\n```',
    );
    expect(find.text('Title', findRichText: true), findsOneWidget);
    expect(find.textContaining('bold', findRichText: true), findsWidgets);
    expect(find.text('quoted', findRichText: true), findsOneWidget);
    expect(find.text('let x = 1;'), findsOneWidget);
  });

  testWidgets('tapping a wikilink reports its target', (tester) async {
    String? opened;
    await pumpMarkdown(tester, '[[Beta]]', onOpenLink: (t) => opened = t);
    await tester.tap(find.text('Beta', findRichText: true));
    expect(opened, 'Beta');
  });

  testWidgets('aliases are shown instead of the target', (tester) async {
    await pumpMarkdown(tester, '[[Beta|the second note]]');
    expect(find.text('the second note', findRichText: true), findsOneWidget);
    expect(find.text('Beta', findRichText: true), findsNothing);
  });

  testWidgets('unresolved links are still tappable', (tester) async {
    String? opened;
    await pumpMarkdown(
      tester,
      '[[Ghost]]',
      isResolved: (_) => false,
      onOpenLink: (t) => opened = t,
    );
    await tester.tap(find.text('Ghost', findRichText: true));
    expect(opened, 'Ghost');
  });

  testWidgets('checkboxes report their document index', (tester) async {
    final toggled = <int>[];
    await pumpMarkdown(
      tester,
      '- [ ] one\n- [x] two',
      onToggleTask: toggled.add,
    );
    final boxes = find.byType(Checkbox);
    expect(boxes, findsNWidgets(2));
    await tester.tap(boxes.at(1));
    await tester.tap(boxes.at(0));
    expect(toggled, [1, 0]);
  });

  testWidgets('re-rendering with new source updates the text', (tester) async {
    await pumpMarkdown(tester, 'first');
    expect(find.text('first', findRichText: true), findsOneWidget);
    await pumpMarkdown(tester, 'second');
    expect(find.text('second', findRichText: true), findsOneWidget);
  });
}
