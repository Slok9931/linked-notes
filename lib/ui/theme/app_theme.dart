import 'package:material_ui/material_ui.dart';

/// Colours specific to notes that are not part of Material's ColorScheme.
@immutable
class NoteColors extends ThemeExtension<NoteColors> {
  const NoteColors({
    required this.wikiLink,
    required this.unresolvedLink,
    required this.tag,
    required this.codeBackground,
  });

  final Color wikiLink;
  final Color unresolvedLink;
  final Color tag;
  final Color codeBackground;

  @override
  NoteColors copyWith({
    Color? wikiLink,
    Color? unresolvedLink,
    Color? tag,
    Color? codeBackground,
  }) {
    return NoteColors(
      wikiLink: wikiLink ?? this.wikiLink,
      unresolvedLink: unresolvedLink ?? this.unresolvedLink,
      tag: tag ?? this.tag,
      codeBackground: codeBackground ?? this.codeBackground,
    );
  }

  @override
  NoteColors lerp(covariant ThemeExtension<NoteColors>? other, double t) {
    if (other is! NoteColors) return this;
    return NoteColors(
      wikiLink: Color.lerp(wikiLink, other.wikiLink, t)!,
      unresolvedLink: Color.lerp(unresolvedLink, other.unresolvedLink, t)!,
      tag: Color.lerp(tag, other.tag, t)!,
      codeBackground: Color.lerp(codeBackground, other.codeBackground, t)!,
    );
  }
}

/// Light and dark themes built from one seed colour.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF7C5CFC);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;
    final colors = isDark
        ? const NoteColors(
            wikiLink: Color(0xFFB8A6FF),
            unresolvedLink: Color(0xFFFFB4AB),
            tag: Color(0xFF7FD6C2),
            codeBackground: Color(0xFF26232F),
          )
        : const NoteColors(
            wikiLink: Color(0xFF5B3FD6),
            unresolvedLink: Color(0xFFB3261E),
            tag: Color(0xFF00796B),
            codeBackground: Color(0xFFF0EDF7),
          );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      extensions: <ThemeExtension<dynamic>>[colors],
      appBarTheme: const AppBarTheme(centerTitle: false),
      dividerTheme: const DividerThemeData(space: 1),
    );
  }
}

extension NoteColorsContext on BuildContext {
  /// Note-specific colours of the current theme.
  NoteColors get noteColors => Theme.of(this).extension<NoteColors>()!;
}
