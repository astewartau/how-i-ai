# Settings

Rules in `CLAUDE.md` are followed most of the time. Deny rules in `~/.claude/settings.json` are enforced every time. Put anything that must never happen in both.

`settings.example.json` shows the shape:

- **deny rules** for machines a work session must never connect to, bulk deletes in synced folders, and reading the secrets file;
- a **SessionStart hook** that prints memory and disk use at the start of each session, so Claude notices before starting something heavy.

Merge what you need into `~/.claude/settings.json`; don't replace the file. Claude Code's documentation lists the full permission syntax.
