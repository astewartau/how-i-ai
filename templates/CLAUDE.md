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

- New work: a new `projects/<p>/work/YYYY-MM-DD-slug/`, README written first from `~/work/templates/work-README.md`. No project: `projects/admin/work/`.
- New data copies: `projects/<p>/data/YYYY-MM-DD-slug/`, README from `~/work/templates/data-README.md`, then `chmod -R a-w`.
- Nothing loose at the top of `~/work`. Never put code in `data/`.
- When work ends: promote consequential results to `data/` and back them up; mark the README `finished` with the backup location; delete caches and temporary files you made.
- Ask before deleting anything that isn't clearly temporary or rebuildable.
- Check: `~/work/check-layout.sh`.

## Rules that never bend

- <for example: personal data never on this machine>
- <for example: `~/onedrive` syncs both ways; never delete from it in bulk>
- Secrets live in `~/.secrets.env` (mode 600). Never print or commit them.

## Guides (read when needed)

- Bunya: read `<path>/BUNYA.md` before doing anything on Bunya.
- <other guides>
