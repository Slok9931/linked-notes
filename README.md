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
