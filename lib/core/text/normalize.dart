final RegExp _whitespace = RegExp(r'\s+');

/// Canonical form used to compare note titles: trimmed, whitespace
/// collapsed and lower-cased.
String normalizeTitle(String title) =>
    title.trim().replaceAll(_whitespace, ' ').toLowerCase();

/// Collapses runs of whitespace into a single space and trims the ends.
String collapseWhitespace(String text) =>
    text.trim().replaceAll(_whitespace, ' ');
