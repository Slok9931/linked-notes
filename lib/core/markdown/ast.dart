/// Inline-level markdown nodes.
sealed class Inline {
  const Inline();
}

class TextInline extends Inline {
  const TextInline(this.text);
  final String text;
}

class BoldInline extends Inline {
  const BoldInline(this.children);
  final List<Inline> children;
}

class ItalicInline extends Inline {
  const ItalicInline(this.children);
  final List<Inline> children;
}

class CodeInline extends Inline {
  const CodeInline(this.code);
  final String code;
}

/// `[[target]]` or `[[target|alias]]`.
class WikiLinkInline extends Inline {
  const WikiLinkInline({required this.target, this.alias});
  final String target;
  final String? alias;
  String get label => alias ?? target;
}

/// `#tag` (stored normalised, without the hash).
class TagInline extends Inline {
  const TagInline(this.tag);
  final String tag;
}

/// Block-level markdown nodes.
sealed class Block {
  const Block();
}

class HeadingBlock extends Block {
  const HeadingBlock({required this.level, required this.children});
  final int level;
  final List<Inline> children;
}

class ParagraphBlock extends Block {
  const ParagraphBlock(this.children);
  final List<Inline> children;
}

class CodeBlock extends Block {
  const CodeBlock({required this.code, this.language});
  final String code;
  final String? language;
}

class ListItem {
  const ListItem({
    required this.children,
    this.depth = 0,
    this.number,
    this.checked,
  });

  final List<Inline> children;

  /// Nesting level, starting at zero.
  final int depth;

  /// Item number for ordered lists, otherwise null.
  final int? number;

  /// `null` for plain items, otherwise the state of a `[ ]` / `[x]` checkbox.
  final bool? checked;
}

class ListBlock extends Block {
  const ListBlock({required this.items, required this.ordered});
  final List<ListItem> items;
  final bool ordered;
}

class BlockquoteBlock extends Block {
  const BlockquoteBlock(this.children);
  final List<Block> children;
}

class RuleBlock extends Block {
  const RuleBlock();
}
