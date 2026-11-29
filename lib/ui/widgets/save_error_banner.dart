import 'package:linked_notes/ui/app_scope.dart';
import 'package:material_ui/material_ui.dart';

/// A banner shown while the last attempt to save notes failed.
class SaveErrorBanner extends StatelessWidget {
  const SaveErrorBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final error = NotesScope.of(context).saveError;
    if (error == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(Icons.error_outline, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Changes could not be saved: $error',
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
