# Setup: instructions for Claude

You are helping someone set up the way of working described in this repository. Read `README.md` and the files in `docs/` first. Then follow these steps.

## Ground rules

- **Ask before writing.** Show each file you plan to create or change, and wait for a yes. Never overwrite an existing file: if one exists (for example `~/.claude/CLAUDE.md`), propose a merged version and show the difference.
- **Move nothing.** Don't move, rename or delete the person's existing files. If their current folders differ from the layout here, describe how they could migrate and let them decide. New work can use the new layout straight away; old folders can move later, or never.
- **Only what they want.** Every part after step 3 is optional. Ask which they want.
- **Keep the always-loaded file short.** The machine `CLAUDE.md` should stay under about 150 lines. Detail goes into guides that are read only when needed, with a one-line pointer.
- **Don't touch Bunya from here.** If the person uses Bunya, they open the SSH connection and approve the Okta push themselves (see `docs/04-bunya.md`). Never run Claude on Bunya.

## Step 1: Ask about their setup

Ask these together, in one message, and keep it short:

1. Which machines do you work on (laptop, desktop, a VM, a server)? Which ones run Claude Code? What is each one for?
2. Where does your code live now? Is it on GitHub?
3. Where do your analyses and data live now? Do you use Bunya? RDM?
4. Where do documents (papers, grants, talks, PDFs) live? OneDrive?
5. Do you keep notes or a to-do list? Where, and in what format?
6. Anything that must never happen? (For example: personal data never on a work machine, never delete from OneDrive, patient data never leaves Bunya.)

## Step 2: Write the machine CLAUDE.md

Start from `templates/CLAUDE.md`. Fill it in from their answers. It goes in `~/.claude/CLAUDE.md` on each machine that runs Claude. If they have several machines, the shared part (the machine table, where things live, rules) can go in a separate file in a private Git repo that every machine pulls, imported with `@path/to/file.md`. See `docs/02-claude-md.md`.

## Step 3: Set up the folder layout

Explain the layout in `docs/03-folder-layout.md` and agree the root (default `~/work`). Then:

1. Create `~/work/projects/` and one folder per project they name, each with `work/`, `data/` and, if needed, `env/`.
2. Copy `templates/work-README.md`, `templates/data-README.md` and `templates/project-README.md` somewhere they keep (for example `~/work/templates/`) and point to them from `CLAUDE.md`.
3. Copy `layout/check-layout.sh` and a config made from `layout/example.conf` (named after the machine's short hostname). Run it once and show the result.
4. Add the layout section from `templates/CLAUDE.md` to their `CLAUDE.md`, with their real paths.

## Step 4 (optional): Bunya

If they use Bunya, go through `docs/04-bunya.md` with them:

1. Check they can already log in to Bunya by SSH with a key (RCC's documentation covers this). If not, stop and point them to it.
2. Add the `Host bunya` block from `bunya/ssh-config.example` to `~/.ssh/config`, with their username.
3. Install `bunya/bunya-connect` and `bunya/bunya-askpass` to `~/.local/bin`.
4. Copy `bunya/BUNYA.md` to where they keep guides, fill in the placeholders (username, Slurm account, project space), and add a one-line pointer to it in `CLAUDE.md`.
5. Offer `bunya/bashrc-snippet.sh` for their Bunya `~/.bashrc` (they apply it themselves over SSH, or you do it through the connection once it is open).

## Step 5 (optional): RDM

Go through `docs/05-rdm.md`. Ask which collections they use and what each holds, and write that into their Bunya guide (a private file: collection names and contents don't belong in a public repo).

## Step 6 (optional): Notes vault

If they want a notes vault, copy `templates/notes/Conventions.md` into it, adapted to their folders and tags, and add a pointer from `CLAUDE.md`. See `docs/07-notes-vault.md`.

## Step 7 (optional): Skills

Offer the skills in `templates/skills/`. Copy the ones they want to `~/.claude/skills/<name>/SKILL.md` and adapt the paths. See `docs/08-skills.md`.

## Step 8 (optional): Always on

If they have, or want, an always-on machine, go through `docs/06-always-on.md` and `remote/`. This needs their own decisions about which machines may connect to which: ask, and write the answer into `CLAUDE.md`.

## Step 9 (optional): Guard rails

Show `settings/settings.example.json`. Help them write deny rules for the things they said must never happen in step 1, and merge them into `~/.claude/settings.json`.

## Finish

Summarise what you set up, what you skipped and why, and where each file is. Suggest they start their next session with something small, such as "start a new piece of work in project X for Y", to see the layout in use.
