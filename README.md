# Linked Notes

An Obsidian-style **networked notes** app built with Flutter. Write markdown,
connect ideas with `[[wikilinks]]`, see what links back, search everything,
and explore your notes as an interactive force-directed graph.

## Features

- **Notes** - create, edit, rename, delete and pin. Each note has a title,
  markdown body, created/updated timestamps and tags. Editing autosaves.
- **Wikilinks** - `[[Note Title]]` and `[[Note Title|alias]]`. Links to missing
  notes are drawn dashed as *unresolved* and can be created with one tap.
  Renaming a note rewrites incoming links so nothing breaks.
- **Backlinks** - every note lists *linked mentions* (notes that link to it)
  and *unlinked mentions* (notes that contain its title as plain text, with a
  one-tap "Link" action that turns the text into a wikilink).
- **Markdown** - a small hand-written parser and renderer: headings, bold,
  italic, inline code, fenced code blocks, bullet/numbered lists, task
  checkboxes (toggle them in the reader), blockquotes, rules and tappable
  wikilinks. No markdown packages.
- **Full-text search** - an inverted index in pure Dart with tokenisation,
  BM25 ranking (title matches weighted higher), prefix matching for
  search-as-you-type, highlighted snippets and tag filters.
- **Graph view** - nodes are notes, edges are links. A force-directed layout
  (repulsion, spring attraction, gravity, damping, cooling) is drawn with a
  `CustomPainter`. Pan, pinch/scroll zoom, drag nodes, tap a node to open the
  note. Node size follows link count. A **local graph** shows N hops around
  the current note.
- **Tags** - inline `#tags`, explicit tags, a tag browser and nested tags such
  as `#project/app` (filtering by `project` includes `project/app`).
- **Storage** - notes live on disk as one JSON file each behind a
  `NoteRepository` interface, so storage is swappable. Import/export the whole
  collection as a folder of `.md` files with YAML front matter.
- **Extras** - light/dark theme, a command-palette quick switcher with fuzzy
  title search (`Ctrl/Cmd+K`), and an undo/redo stack in the editor with a
  formatting toolbar.

## Screenshots

> Placeholders - add your own captures under `docs/screenshots/`.

| Notes | Note + backlinks | Graph |
| --- | --- | --- |
| _coming soon_ | _coming soon_ | _coming soon_ |

## Architecture

```
lib/
  core/    pure Dart - no Flutter imports, fully unit-tested
    models/    Note
    markdown/  AST, inline + block parser, checkbox toggling
    links/     wikilink extraction, LinkIndex (backlinks), link rewriting
    tags/      #tag parsing, nested tag helpers, tag tree
    search/    tokenizer, inverted index (BM25), snippets, fuzzy matcher
    graph/     graph model, local subgraph, force-directed layout
    editing/   undo/redo stack, text edit operations
    export/    front matter, note <-> .md codec, safe file names
    text/      spans, code ranges, excerpts, previews, dates
  data/    repositories and stores (JSON files, in-memory, .md archive)
  state/   ChangeNotifier controllers (notes, settings)
  ui/      screens, widgets, graph painter, theme
  main.dart
```

Layers only depend downwards: `ui -> state -> data -> core`. State management
is plain `ChangeNotifier` exposed through `InheritedNotifier` scopes
(`NotesScope`, `SettingsScope`); no state-management package is used.
See [docs/architecture.md](docs/architecture.md) for the data flow and the
reasoning behind the main decisions.

### Dependencies

| Package | Why |
| --- | --- |
| Flutter SDK | UI |
| `path_provider` | locate the app documents directory (used only in `main.dart`) |
| `flutter_test` (dev) | tests |

Everything else - markdown, search, graph layout, front matter, fuzzy
matching - is implemented in this repository.

