# Notes vault

My notes are plain markdown files in a OneDrive folder, opened in Obsidian. A conventions file inside the vault says how it is organised, so Claude files a new note where I would and keeps the to-do list current.

## Structure

```
notes/
  Home.md          start here: links to everything
  Todo.md          the action list
  Conventions.md   how the vault works (start from templates/notes/Conventions.md)
  Projects/        one note per project: context, decisions and its findings
  Areas/           ongoing responsibilities (supervision, teaching, admin)
  Reference/       facts to look up
  Drafts/          emails and documents waiting to be sent
  Log/             one daily note per day: plan and log
  Templates/       templates for new notes
```

## What the conventions file sets

- Folders and what goes in each.
- Note names: sentence case, unique across the vault, no dates except daily notes.
- Frontmatter on every note: `type`, `status` (`active`, `waiting`, `parked`, `done`, `abandoned`: the same words as the work READMEs), `tags` from a fixed list, `updated`.
- A project note's `## Findings`: what someone starting new work on the project should know first, one line each naming the work folder it came from. `finish-work` adds them ([Folder layout](03-folder-layout.md), "Project README").
- Tasks live only in `Todo.md`, each linking the note with its context, with due and planned dates in a fixed format.
- Bugs in software you maintain go in the repo's GitHub issues, not the vault.
- No passwords, keys or 2FA codes, ever.

## What Claude does with it

With a mail and calendar connection, a skill can read new email and the calendar, update `Todo.md`, file meeting notes and draft replies for me to check. Another reads the to-do list, calendar and email and suggests what to do with the time I have. See [Skills](08-skills.md).

OneDrive syncs both ways: deleting a note deletes it everywhere. Never point cleanup scripts at it.
