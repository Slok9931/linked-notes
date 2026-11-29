import 'package:flutter/services.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/state/settings_controller.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:linked_notes/ui/screens/home_screen.dart';
import 'package:linked_notes/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget: wires the controllers into the tree and sets up theming
/// and the global quick-switcher shortcut.
class LinkedNotesApp extends StatefulWidget {
  const LinkedNotesApp({
    required this.notes,
    required this.settings,
    super.key,
    this.exportDirectory = '',
    this.importDirectory = '',
  });

  final NotesController notes;
  final SettingsController settings;
  final String exportDirectory;
  final String importDirectory;

  @override
  State<LinkedNotesApp> createState() => _LinkedNotesAppState();
}

class _LinkedNotesAppState extends State<LinkedNotesApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  void _openSwitcher() {
    final context = _navigatorKey.currentContext;
    if (context != null) openQuickSwitcher(context);
  }

  static ThemeMode _mode(ThemeChoice choice) => switch (choice) {
    ThemeChoice.system => ThemeMode.system,
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
  };

  @override
  Widget build(BuildContext context) {
    return NotesScope(
      controller: widget.notes,
      child: SettingsScope(
        controller: widget.settings,
        child: AppPaths(
          exportDirectory: widget.exportDirectory,
          importDirectory: widget.importDirectory,
          child: Builder(
            builder: (context) {
              final choice = SettingsScope.of(context).theme;
              return MaterialApp(
                title: 'Linked Notes',
                debugShowCheckedModeBanner: false,
                navigatorKey: _navigatorKey,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: _mode(choice),
                builder: (context, child) => CallbackShortcuts(
                  bindings: <ShortcutActivator, VoidCallback>{
                    const SingleActivator(
                      LogicalKeyboardKey.keyK,
                      control: true,
                    ): _openSwitcher,
                    const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                        _openSwitcher,
                  },
                  child: Focus(
                    autofocus: true,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                home: const HomeScreen(),
              );
            },
          ),
        ),
      ),
    );
  }
}
