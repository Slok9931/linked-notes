# Supported markdown

| Syntax | Result |
| --- | --- |
| `# Heading` ... `###### Heading` | Headings (a `#` without a following space is a tag) |
| `**bold**`, `__bold__` | Bold |
| `*italic*`, `_italic_` | Italic (intraword `_` is left alone) |
| `` `code` `` | Inline code |
| ```` ```lang ```` fences | Code block |
| `- item`, `* item`, `+ item` | Bullet list, nested by indentation |
| `1. item`, `1) item` | Numbered list |
| `- [ ] task`, `- [x] done` | Checkboxes, toggled from the reader |
| `> quote` | Blockquote (may contain other blocks) |
| `---`, `***`, `___` | Horizontal rule |
| `[[Note]]`, `[[Note\|alias]]` | Wikilinks |
| `#tag`, `#project/app` | Tags (nested with `/`) |
| `\*` | Backslash escapes |

Links, tags and checkboxes inside code are ignored.
