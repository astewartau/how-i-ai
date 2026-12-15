# Guards

Limits and clean-up for a machine where Claude runs many sessions, agents, builds, dev servers and browsers. I added them after my work VM ran out of memory and hung for two and a half hours with 16 sessions open. The scripts are named for that VM, and they work on any Linux machine.

| File | What it does |
|---|---|
| `vm-health` | Prints memory, disk, swap, leftover processes and the number of serious layout problems (or that the machine has no layout config). `--hook` is the short version for Claude's SessionStart hook: each session starts knowing what is tight, and over a limit it starts the clean-ups below. Alone, it gives the full report with the biggest folders. |
| `vm-cleanup` | Frees disk without losing anything that can't be rebuilt: idle `cargo` build folders, old test binaries, worktrees already merged, unused container images, and at 85% disk the package caches and the journal. It also keeps the last 30 days of the `guard-writes` log. A dry run unless given `--apply` or `--auto`. What it won't delete goes on a list for you. |
| `reap-orphans` | Ends processes left behind by Claude sessions that have gone (re-parented, over 24 h old and idle for 2 `--kill` runs; 1 h and 1 run when memory is low). A report unless given `--kill`; only `--kill` runs count. Keep a process by adding a regex to `~/.config/reap-orphans/keep`. |
| `claude-whoami` | Prints which Claude account (email) and session this is, as the `claude:` line for a work README. With several accounts on one machine, name them with `CLAUDE_ACCOUNTS` in the layout config (`~/.claude=work ~/.claude-personal=personal`). The chat's title isn't visible from the shell: a session that can describe itself (a remote session's `get_session`) adds it in quotes. |
| `buildq` | Runs a heavy command (a build) once one of N machine-wide slots is free (`BUILDQ_SLOTS`, default 2), and refuses at 90% disk. `buildq status` shows who holds each slot. |
| `systemd/` | User units and timers: `vm-cleanup --auto` daily, `reap-orphans --kill` hourly. |
| `user-slice-memory.conf` | A memory cap for everything your user runs, so the machine stays reachable over SSH. |
| `earlyoom.default` | Kills the largest Claude, node, browser or Python process before the machine locks up. |

## Install

1. Clone this repo to `~/code/how-i-ai`, and link the scripts onto your PATH: `ln -s ~/code/how-i-ai/guards/{vm-health,vm-cleanup,reap-orphans,buildq,claude-whoami} ~/.local/bin/`.
2. Copy `systemd/*` to `~/.config/systemd/user/`, then `systemctl --user daemon-reload && systemctl --user enable --now vm-cleanup.timer reap-orphans.timer`.
3. With sudo: the memory cap (`user-slice-memory.conf`, sizes changed for your machine), `earlyoom` with `earlyoom.default`, and some swap.
4. Add the SessionStart hook from `settings/settings.example.json`.
5. Tell Claude in `CLAUDE.md` to run heavy builds through `~/.local/bin/buildq` (give the full path: `~/.local/bin` is not on PATH in non-interactive shells), and to stop the servers and browsers it starts.

Settings: `vm-health` reads `DISK_WARN`, `DISK_STOP`, `MEM_WARN` and `MEM_STOP` from the environment. `vm-health`, `vm-cleanup`, `claude-whoami` and `branch-start` read the layout config (`layout/layout-conf` finds it): `WORKTREES_DIR`, `CODE_ROOTS`, `ROOTS` and `GROUP_ROOTS` (whose work folders' `tmp/` `vm-cleanup` lists when large, never deletes), and `CLAUDE_ACCOUNTS`. `reap-orphans` treats user services matching `REAP_ORPHANS_UNITS` (a regex, default `claude-remote[\w-]*`, the units in `remote/`) as Claude's. `vm-cleanup` uses passwordless `sudo -n` for the journal; without it that step just fails and the rest carries on.
