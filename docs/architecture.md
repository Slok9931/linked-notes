# Architecture

## Layers

| Layer | Depends on | Notes |
| --- | --- | --- |
| `core/` | Dart only | Models and algorithms. No `dart:io`, no Flutter. |
| `data/` | `core`, `dart:io` | Repository interface plus JSON-file and in-memory implementations, markdown archive, settings store. |
| `state/` | `core`, `data`, `ChangeNotifier` | `NotesController` and `SettingsController`. |
| `ui/` | everything above | Screens, widgets, painters. |

Keeping `core/` free of Flutter makes the interesting logic (parsing, link
resolution, ranking, layout) testable with plain `flutter test` and fast.

## Data flow

```
user edit -> NoteEditor -> (debounced) NotesController.updateBody
                                   |-> notifyListeners -> NotesScope rebuilds
                                   |-> NoteRepository.save (async)
derived data (all lazy, invalidated on every change):
  LinkIndex   backlinks, unlinked mentions, unresolved links
  SearchIndex incrementally updated for changed notes only
  tag index   tag -> note ids  -> tag tree
  GraphData   nodes + edges from LinkIndex
```

## Key decisions

- **Titles are unique** (case/whitespace-insensitive). Wikilinks resolve by
  title, so uniqueness keeps them unambiguous. Creating or renaming to a clash
  gets a numeric suffix or is rejected respectively.
- **Renames rewrite links.** `rewriteWikiLinks` updates every `[[Old]]` and
  `[[Old|alias]]` so a rename never creates unresolved links.
- **Tags are derived plus explicit.** Inline `#tags` come from the body;
  explicit tags are stored on the note. Both feed search filters and the tag
  tree. Code blocks and spans are never scanned for links or tags.
- **Search** is a classic inverted index: term -> {note -> title/body counts}.
  Scoring is BM25 with title matches weighted 3x, a bonus for exact/leading
  title matches, AND semantics across terms, and prefix expansion for the last
  term. Snippets are built around the first match with highlight ranges.
- **Graph layout** is a spring embedder: inverse-square repulsion between all
  pairs (O(n^2) per step, fine for personal vaults), Hooke springs on edges,
  weak gravity, damping, a velocity cap and an alpha "temperature" that cools
  so the simulation always settles. A ticker steps it and a `CustomPainter`
  repaints through a `ValueNotifier`, so simulation frames do not rebuild
  widgets. Coincident nodes are separated deterministically; positions can
  seed the next layout so the graph does not jump when notes change.
- **Storage** is an interface. The JSON implementation writes a temp file and
  renames it for atomic saves, encodes ids into safe file names and skips
  corrupt files instead of failing the whole load.
- **Editor undo/redo** uses `UndoStack<TextSnapshot>` with coalescing, and
  keyboard shortcuts are routed to it so toolbar and keys agree.
