# <Your name>'s computers

Facts about my own computers and files. The rules are in `~/code/how-i-ai/RULES.md`, imported next to this file by every machine file. Keep this short: it is loaded in every session. (Save as `~/code/<private-repo>/MY-COMPUTERS.md`.) Lines marked `<UQ example>` show a University of Queensland setup: replace them with your own, or delete them.

## Machines

| SSH name | Hostname | What it is for | Runs Claude | Holds |
|---|---|---|---|---|
| `laptop` | `<hostname>` | <the machine I use directly> | <yes/no> | <work and personal files> |
| `<work-vm>` | `<hostname>` | <work development, mostly driven through Claude; always on> | yes | <work only> |
| `<UQ example>` `bunya` | `bunya.rcc.uq.edu.au` | UQ's cluster: heavy compute and research data | never (RCC's rule) | research data |

## Who may connect to whom

<One line per machine, or a small table. Name anything that must never connect, and how it is enforced (Tailscale policy, deny rules, the guard-commands hook).>

## Accounts

- Claude: <which accounts, on which machines; if one machine has two, their config folders>.
- GitHub: <user or organisations>. Cloud storage: <e.g. UQ OneDrive, mounted at `~/onedrive`>.
- `<UQ example>` Cluster: user `<username>`, Slurm account `<account>` (details in my cluster file below).

## Where things live

| What | Where |
|---|---|
| Code | `~/code/<repo>`, flat (worktrees in `~/code/.worktrees/`) |
| Projects | `~/projects/<project>/{work,data,env,previews}` on <machines>; temporary files in the work folder's `tmp/` |
| `<UQ example>` Documents | `~/onedrive`: Claude writes in <folders, e.g. `research`, `teaching`>; the top and the provider's own folders are mine |
| `<UQ example>` Notes and to-do | `~/onedrive/notes` (follow its `Conventions.md`) |
| `<UQ example>` Research data, heavy results | Bunya scratch and RDM; bring back only small results |
| `<UQ example>` My guides | Before any Bunya work, read `~/code/how-i-ai/bunya/BUNYA.md`, then my details in `~/code/<private-repo>/BUNYA.md` |

`<UQ example>` `~/onedrive` syncs both ways: deleting there deletes everywhere. Never point cleanup at it.

## Projects and permissions

- Projects (the same names on every machine and on the cluster): <name: one line each>.
- Each project's data permissions preset (how-i-ai `docs/12-data-permissions.md`): <e.g. project x: open access; project y: group only; project z: ask (data agreement being checked)>.
- Cluster collections: listed in my cluster file, never here if this file is public.

## Rules that never bend

- <e.g. personal data never on the work VM; the work VM never connects to the home NAS>

## Where I differ from how-i-ai

- <a rule here that deliberately overrides RULES.md, labelled as an override, with the reason; none is fine>

## Keeping this current

This is my private repo `<github-user>/<private-repo>`, checked out at `~/code/<private-repo>` on every machine that runs Claude. Commit and push changes; each machine pulls hourly (`git pull --ff-only` on a user timer).
