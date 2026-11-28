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

## Getting started

Requirements: Flutter 3.22 or newer (Dart 3.4+).

```bash
git clone https://github.com/Slok9931/linked-notes.git
cd linked-notes

# The repository contains the Dart sources only. Generate the platform
# folders once, then remove the template test that `flutter create` adds:
flutter create --platforms=android,ios,linux,macos,windows,web --project-name linked_notes .
rm -f test/widget_test.dart

flutter pub get
flutter run
```

Notes are stored in `<app documents>/linked_notes/notes/` as one JSON file
each. Settings are in `settings.json` next to it.

### Import and export

Use the overflow menu on the home screen. Both dialogs take a folder path
(there is deliberately no file-picker dependency) and are pre-filled with
`<app documents>/linked_notes/export` and `.../import`.

- **Export** writes `Title.md` per note with front matter (`id`, `title`,
  `created`, `updated`, `pinned`, `tags`).
- **Import** reads every `.md`/`.markdown` file below a folder. Files without
  front matter work too (title from the file name). A known id is replaced
  only by a newer copy; a title that already exists under another id is
  skipped as a duplicate.

### Keyboard

| Keys | Action |
| --- | --- |
| `Ctrl/Cmd + K` | Quick switcher (fuzzy search, Enter to open or create) |
| `Ctrl/Cmd + Z` | Undo in the editor |
| `Ctrl + Shift + Z`, `Cmd + Shift + Z`, `Ctrl + Y` | Redo in the editor |

## Testing

```bash
flutter analyze
flutter test
```

Unit tests cover the parsers, link and backlink index, search ranking,
fuzzy matching, graph layout (convergence, no NaN), tag parsing, undo stack,
text operations, repositories (round trips) and the controllers. Widget tests
cover the home, note, search, tag and graph screens.

## Roadmap

- [ ] Markdown: external links, images, tables, headings as link targets
      (`[[Note#Heading]]`)
- [ ] Wikilink autocompletion while typing `[[`
- [ ] Folder picker for import/export
- [ ] Barnes-Hut approximation for very large graphs
- [ ] Graph filters (tags, orphans) and colour groups
- [ ] Alternative repositories (SQLite, cloud sync)
- [ ] Note templates and a daily note
- [ ] Localisation

## Known limitations

- Import/export and storage use `dart:io`, so the web target is not supported
  for persistence.
- Titles must be unique; headings are not link targets yet.
- The graph layout is O(n^2) per step, which is comfortable for a few
  hundred notes.

## License

[MIT](LICENSE)

