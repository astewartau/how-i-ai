# Guards

Limits and clean-up for a machine where Claude runs many sessions, agents, builds, dev servers and browsers. They work on any Linux machine; why they exist is in [docs/06](../docs/06-always-on.md#guards).

| File | What it does |
|---|---|
| `vm-health` | Prints memory, root disk, swap, leftover processes, the number of serious layout problems (or that the machine has no layout config) and how many words load at session start (`~/.claude/CLAUDE.md`, each `CLAUDE.md` from the start folder up, their `@` imports, the memory index of the start folder's git repo and the `description:` of each skill in `~/.claude/skills/`) against the budget. `--hook` is the short version for Claude's SessionStart hook: each session starts knowing what is tight, and over a limit it starts the clean-ups below (with no units installed, it says how to run them). Alone, it gives the full report with the biggest folders. |
| `vm-cleanup` | Frees space on the root disk without losing anything that can't be rebuilt: idle `cargo` build folders, old test binaries, worktrees already merged (kept while they hold ignored files outside build and cache folders such as `target/`, `node_modules/` and `__pycache__/`), unused container images, and at `DISK_WARN` the package caches and the journal. It also keeps the last 30 days of the `guard-writes` log. A dry run unless given `--apply` or `--auto`. What it won't delete goes on a list for you. |
| `reap-orphans` | Ends processes left behind by Claude sessions that have gone (re-parented, over 24 h old and idle for 2 `--kill` runs; 1 h and 1 run when memory is under `MEM_WARN`). A report unless given `--kill`; only `--kill` runs count. Keep a process by adding a regex to `~/.config/reap-orphans/keep`. |
| `secret-set` | Sets one variable in `~/.secrets.env` (or `SECRETS_FILE`): `<command printing the value> \| secret-set NAME [--comment TEXT]`, or at a terminal it asks without echoing. Replaces NAME's line where it is, or appends it; rewrites the file in one step with mode 600; prints only `added` or `replaced`, never the value. This is how Claude stores or rotates a secret: `guard-commands` stops it reading the file. |
| `claude-whoami` | Prints the `claude:` line for a work README: `claude: <account> account (<email>) · "<session title>" · <date>`. The title isn't visible from the shell: give it with `--title` or `CLAUDE_SESSION_TITLE` (a remote session's `get_session` returns it); without one, it prints `title not recorded (session <8-character id>)` in its place, or `title not recorded` with no session id. With several accounts on one machine, name them with `CLAUDE_ACCOUNTS` in the layout config (`~/.claude=work ~/.claude-personal=personal`). `--json` prints every field. |
| `buildq` | Runs a heavy command (a build) once one of N machine-wide slots is free (`BUILDQ_SLOTS`, default 2), and refuses at `DISK_STOP` disk. `buildq status` shows who holds each slot. |
| `limits` | The disk and memory limits (`DISK_WARN`, `DISK_STOP`, `MEM_WARN`, `MEM_STOP`) that `vm-health`, `vm-cleanup`, `buildq` and `reap-orphans` read. |
| `systemd/` | User units and timers: `vm-cleanup --auto` daily, `reap-orphans --kill` hourly, and `how-i-ai-pull` hourly (`git pull --ff-only` of `~/code/how-i-ai`; with local changes it fails and leaves them). |
| `user-slice-memory.conf` | A memory cap for everything your user runs, so the machine stays reachable over SSH. |
| `earlyoom.default` | Kills the largest Claude, node, browser or Python process before the machine locks up. |

## Install

1. Clone this repo to `~/code/how-i-ai`, and link the scripts onto your PATH: `ln -s ~/code/how-i-ai/guards/{vm-health,vm-cleanup,reap-orphans,buildq,claude-whoami,secret-set} ~/.local/bin/`.
2. Copy `systemd/*` to `~/.config/systemd/user/`, then `systemctl --user daemon-reload && systemctl --user enable --now vm-cleanup.timer reap-orphans.timer how-i-ai-pull.timer`.
3. With sudo: the memory cap (`user-slice-memory.conf`, sizes changed for your machine), `earlyoom` with `earlyoom.default`, and some swap.
4. Add the SessionStart hook from `settings/settings.example.json`.

Settings: the limits are in `limits` (percent of the disk used, percent of memory available); a variable of the same name in the environment overrides one. `vm-health` also reads `WORD_BUDGET` (default 3000) from the environment. `vm-health`, `vm-cleanup`, `claude-whoami`, `branch-start` and `branch-status` read the layout config (`layout/layout-conf` finds it): `WORKTREES_DIR`, `CODE_ROOTS`, `ROOTS` and `GROUP_ROOTS` (whose work folders' `tmp/` `vm-cleanup` lists when large, never deletes), and `CLAUDE_ACCOUNTS`. `reap-orphans` treats user services matching `REAP_ORPHANS_UNITS` (a regex, default `claude-remote[\w-]*`, the units in `remote/`) as Claude's. `vm-cleanup` uses passwordless `sudo -n` for the journal; without it that step just fails and the rest carries on.
