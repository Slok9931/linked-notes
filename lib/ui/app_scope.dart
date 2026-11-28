import 'package:flutter/widgets.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/state/settings_controller.dart';

/// Makes the [NotesController] available to the widget tree and rebuilds
/// dependants whenever it notifies.
class NotesScope extends InheritedNotifier<NotesController> {
  const NotesScope({
    required NotesController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  /// The controller; the calling widget rebuilds when notes change.
  static NotesController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<NotesScope>();
    assert(scope != null, 'No NotesScope found above this context.');
    return scope!.notifier!;
  }

  /// The controller without subscribing to changes (for event handlers).
  static NotesController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<NotesScope>();
    assert(scope != null, 'No NotesScope found above this context.');
    return scope!.notifier!;
  }
}

/// Makes the [SettingsController] available to the widget tree.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    required SettingsController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this context.');
    return scope!.notifier!;
  }

  static SettingsController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this context.');
    return scope!.notifier!;
  }
}

/// Default folders used by the import and export dialogs.
class AppPaths extends InheritedWidget {
  const AppPaths({
    required this.exportDirectory,
    required this.importDirectory,
    required super.child,
    super.key,
  });

  final String exportDirectory;
  final String importDirectory;

  static AppPaths of(BuildContext context) {
    final paths = context.dependOnInheritedWidgetOfExactType<AppPaths>();
    assert(paths != null, 'No AppPaths found above this context.');
    return paths!;
  }

  @override
  bool updateShouldNotify(AppPaths oldWidget) =>
      exportDirectory != oldWidget.exportDirectory ||
      importDirectory != oldWidget.importDirectory;
}
