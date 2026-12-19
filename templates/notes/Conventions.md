---
type: reference
status: active
tags: [meta]
updated: YYYY-MM-DD
---
# Conventions

How this vault is organised. Everything is plain markdown, so it reads in any editor; open the folder as an Obsidian vault for links and search.

## Folders

| Folder | Holds | `type` |
|---|---|---|
| (root) | [[Home]], [[Todo]], [[Conventions]] | `moc`, `reference` |
| `Projects/` | One note per research or software project | `project` |
| `Areas/` | Ongoing responsibilities with no end date (supervision, teaching, admin) | `area` |
| `Reference/` | Facts to look up: data locations, how-tos | `reference` |
| `Drafts/` | Emails and documents waiting to be sent | `draft` |
| `Log/` | One daily note per day, named `YYYY-MM-DD`: that day's plan and log | `log` |
| `Templates/` | Templates for new notes | |

Only create a new folder when a group grows past about eight notes.

## Note names

- The file name is the note's title: sentence case, words separated by spaces, no dates except daily notes.
- Names are unique across the vault, so `[[Name]]` always resolves.
- Drafts are named `Reply to <person> - <topic>`.

## Frontmatter

Every note except templates starts with:

```yaml
---
type: project | area | meeting | reference | draft | log | moc
status: active | waiting | parked | done | abandoned
tags: [topic, topic]
updated: YYYY-MM-DD
---
```

Change `updated` whenever the note's content changes.

## Topic tags

Use only the tags in this table. Add a tag here first if a new one is really needed.

| Tag | For |
|---|---|
| `<topic>` | <what it covers> |
| `meta` | Notes about the vault itself |

## Links

- Every note is linked from at least one hub: [[Home]], a project index, an area note or the drafts index. A note nothing links to is lost.
- Files outside the vault are given as paths or web links. Don't copy data or documents into the vault.

## Project findings

A project note has a `## Findings` section: what someone starting new work on the project should know first, including what was tried and didn't work. One line per finding, stated as a present fact, with the path of the work folder that holds the detail. A line is edited or removed when later work changes it, so the section stays short.

## Tasks

- Actions live in [[Todo]] as checkboxes, each linking the note with the context. Notes hold context and decisions, not their own task lists.
- Due dates go at the end: `(due YYYY-MM-DD)`. A task planned for a particular day also gets `(plan YYYY-MM-DD)` and appears in that day's daily note.
- Done tasks are ticked with the date and removed within a day, after anything worth keeping is in the linked note.

## Software bugs

Bugs and fixes for software you maintain go in that repository's issues. A note may link an issue but doesn't restate it.

## Safety

- No passwords, keys or 2FA codes, ever.
- The vault syncs both ways: deleting a note deletes it everywhere.
