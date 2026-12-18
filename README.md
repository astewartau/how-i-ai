# How I AI

How I set up my computers and files so that Claude Code can do a large share of my research work: software development, HPC jobs on Bunya, data management and admin. Written for my research group at UQ, and usable by anyone.

> **To use it:** clone this repo to `~/code/how-i-ai`, open Claude Code and say
> *"Read ~/code/how-i-ai and help me set this up. Start with SETUP.md."*
>
> Claude will ask you questions, look through what is on your machines, and agree a plan with you for reorganising your files. It moves things in batches you approve, keeps a log so any move can be undone, and sets up only the parts you want. Expect it to take a few sessions.

## The whole layout on one screen

```
every machine that does work (laptop, work VM)        Bunya (UQ's cluster; Claude drives it over SSH)
~/code/<repo>/              one per repo, flat        ~/code/<repo>/
~/code/.worktrees/          one per open branch       $SCR/projects/<project>/        same shape as ~/projects
~/code/how-i-ai/            this repo: RULES.md,      $PROJ/projects/<project>/       for projects too big for $SCR
                            templates, scripts        $SCR/{cache,tmp}/
~/code/<private-repo>/      the person's own facts    RDM /QRISdata/Qxxxx/            one collection per research
~/projects/<project>/                                                                 project: archives + READMEs
    README.md               purpose, status, permissions (research data), repos, decisions
    work/YYYY-MM-DD-slug/   one piece of work, README first; tmp/ inside for its temporary files
    data/YYYY-MM-DD-slug/   copies and promoted results, read-only
    env/                    the project's environment (uv, from a lock file)
    previews/<name>/        what a preview service serves (optional)
~/onedrive/                 documents (papers, grants, talks) and the notes vault
~/.claude/CLAUDE.md  ->  ~/code/<private-repo>/machines/<machine>.md
                         imports RULES.md and MY-COMPUTERS.md
```

## The idea

Claude does good work when it knows where things are, what they are for and what the rules are. Every new session starts knowing nothing, so that knowledge is written down once, in plain markdown files, in places Claude always looks:

1. **Rules and facts, loaded in every session, one copy of each.** [`RULES.md`](RULES.md) (in this repo) says where things go, where Claude may write, and how to move, delete and branch. The person's own `MY-COMPUTERS.md` and machine file (in a private repo) say which machines they have, where their files live and what their projects are. Together they stay short (the budget is in `RULES.md`, "Files stay small").
2. **A documented place for everything.** Code, analyses, data, environments, documents and notes each have one place, the same on every machine and on Bunya. Every analysis and every data copy gets a dated folder with a README saying what it is, where it came from, whether it is finished and where it is backed up.
3. **Guides read only when needed**, such as a Bunya user guide with RCC's rules, and **skills** (saved routines) for jobs that repeat.
4. **Nothing grows forever.** Every record belongs to a piece of work that finishes, or is rewritten to describe now. History comes from git and session transcripts.

Because everything is documented, any session, even a brand new one, understands whatever it comes across in its full context. It can use it, build on it, add to it or put something new in the right place, without anyone explaining anything.

On top of that, optional and independent of the above:

5. **Always on:** Claude Remote Control on an always-on machine, so I can start and follow sessions from my phone; Tailscale to connect my machines, show previews and pass secrets in.
6. **Dictation:** I talk to Claude more than I type. Spoken prompts carry much more context.

## Three layers

| Layer | For | What |
|---|---|---|
| **Generic** | anyone | `RULES.md`, `docs/` 01–03 and 06–12, `templates/`, `layout/` (check and `example.conf`), `settings/`, `guards/`, `branches/`, `remote/` |
| **UQ and lab** | people at UQ, and my research group | `bunya/` (guide, login helper, `jsub`), `docs/04-bunya.md`, `layout/bunya.conf`, the `bunya-login` and `submit-job` skills, the lab's shared project space |
| **Personal** | each person, in their own private repo | `MY-COMPUTERS.md`, `machines/<machine>.md`, `layout/<hostname>.conf`, their `BUNYA.md` (account, project space, RDM collections). Made from `templates/` during setup; never in this repo |

## What's here

| Path | What it is |
|---|---|
| [`RULES.md`](RULES.md) | The rules every session loads, imported from each machine's `CLAUDE.md` |
| [`SETUP.md`](SETUP.md) | Instructions for Claude: a minimum setup in one session, and the full setup for a new person, step by step |
| [`docs/`](docs/) | The reasoning and details behind each part |
| [`templates/`](templates/) | The person's own files (`my-computers.md`, `machine.md`), README templates, a notes-vault conventions file, skills |
| [`layout/`](layout/) | A read-only layout check script and its configs |
| [`bunya/`](bunya/) | Working with UQ's Bunya cluster through Claude: login helper, RCC rules, job template, `jsub` (checks and records every job), environment settings |
| [`remote/`](remote/) | Running Claude Remote Control as an always-on service |
| [`settings/`](settings/) | Claude Code settings, a hook that refuses commands that must never run, and a Tailscale policy example |
| [`guards/`](guards/) | Memory and disk guards for a machine running many sessions: health check, cleanup, leftover-process reaper, build queue, `claude-whoami` |
| [`branches/`](branches/) | `branch-start` (a branch with its goal in its first commit) and `branch-status` (every open branch, its goal and status) |
| [`tests/`](tests/) | Tests for the scripts, run by GitHub on every change |

## Docs

- [Principles](docs/01-principles.md): why this works, and the reason for each rule
- [CLAUDE.md](docs/02-claude-md.md): the rules file, your facts file and your machine file
- [Folder layout](docs/03-folder-layout.md): a documented place for everything
- [Bunya](docs/04-bunya.md): letting Claude run HPC work within RCC's rules, and research data on UQ's RDM
- [Always on](docs/06-always-on.md): Remote Control, Tailscale, secrets
- [Notes vault](docs/07-notes-vault.md): notes and a to-do list Claude can keep current
- [Skills](docs/08-skills.md): routines I use every day
- [Memory](docs/09-memory.md): what Claude remembers between sessions, and keeping it small
- [Tasks as a tree](docs/10-orchestration.md): a problem found mid-task becomes its own chat, placed under the task it serves, reporting back when done
- [Optional extras](docs/11-extras.md): web previews and a page for passing secrets in, over Tailscale
- [Data permissions](docs/12-data-permissions.md): the questions each dataset answers, and five presets

## Updating

Your clone is pulled every hour by the user timer in [`guards/systemd/`](guards/systemd/) (`how-i-ai-pull.timer`, installed in `SETUP.md`, step 4), so your hooks, scripts and skills follow `main` within the hour. `main` only takes changes whose `check` workflow passed. There are no tags: to stay on one version, stop the timer (`systemctl --user disable --now how-i-ai-pull.timer`) and check out a commit. If a hook misbehaves: each hook lets the command through when it fails itself, and you can remove its entry from `~/.claude/settings.json` and open an issue.

## This is my setup

It describes how I work. Take what's useful and change the rest. If you find a better way, or something here is wrong, please contribute (see [CONTRIBUTING.md](CONTRIBUTING.md)). If the group finds parts worth standardising, such as the Bunya guide or the README fields, this is a place to agree on them.

Ashley Stewart
