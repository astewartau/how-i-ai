# This machine: <name> (<what it is for>)

<One or two lines: what kind of work happens here, and anything unusual about it.>

## My machines

| Name | What it is for | Runs Claude |
|---|---|---|
| <laptop> | <the machine I use directly> | <yes/no> |
| <work VM> | <development, mostly driven through Claude> | <yes> |

<Which machines may connect to which. Anything that must never connect.>

## Where things live

| What | Where |
|---|---|
| Code | `~/code/<repo>`, flat; every repo on GitHub |
| Analyses | `~/work/projects/<project>/work/YYYY-MM-DD-slug/` (README first) |
| Data | `~/work/projects/<project>/data/YYYY-MM-DD-slug/` (read-only, README) |
| Environments | `~/work/projects/<project>/env/` |
| One-offs, admin | `~/work/projects/admin/work/` |
| Documents (papers, grants, talks, PDFs) | `~/onedrive/<folders>` |
| Notes and to-do | `~/onedrive/notes` (read its `Conventions.md`) |
| Temporary | `~/work/scratch-large/` (may be deleted any time) |

## Layout rules

- New work: a new `projects/<p>/work/YYYY-MM-DD-slug/`, README written first from `~/code/how-i-ai/templates/work-README.md` (`new-work` skill). No project: `projects/admin/work/`.
- New data copies: `projects/<p>/data/YYYY-MM-DD-slug/`, README from `~/code/how-i-ai/templates/data-README.md`, then `chmod -R a-w`.
- Each project's README sets its privacy class. Private classes are owner-only.
- Nothing loose at the top of `~/work`. Never put code in `data/`.
- When work ends, follow the `finish-work` skill: back up what matters, then delete what isn't needed.
- No old copies: when there is a newer version, the old copy of data, code, drafts or figures goes. Results of experiments are outcomes: keep them. Return to a piece of work in its own folder instead of copying it.
- Ask before deleting anything you didn't create, or that isn't clearly temporary or rebuildable.
- Check: `~/code/how-i-ai/layout/check-layout.sh` (`--serious` for the serious problems only).

## Rules that never bend

- <for example: personal data never on this machine>
- <for example: `~/onedrive` syncs both ways; never delete from it in bulk>
- Secrets live in `~/.secrets.env` (mode 600). Never print or commit them.

## Guides (read when needed)

- Bunya: read `<path>/BUNYA.md` before doing anything on Bunya.
- Briefing an agent or worker: use the `brief` skill.
- Writing anything for a reader (email, report, slides, abstract, paper, a report back after a long task): use the `write-for-audience` skill. Decide what they need; don't pass on what happens to be in context.
- <other guides>

## Memory

One fact per file; the index stays under about 100 lines. Update a memory before adding a new one; delete ones that turn out wrong. Everything loaded at session start stays under about 200 lines.
