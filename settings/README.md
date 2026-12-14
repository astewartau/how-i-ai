# Settings

Rules that must never be broken go in three places, because each catches what the others miss:

1. **A line in `CLAUDE.md`**, so Claude knows the rule and why it exists. Followed most of the time.
2. **A check that runs before every command.** `guard-commands` is a Claude Code hook (PreToolUse) that looks at each shell command before it runs and refuses ones that delete inside a synced folder, read the secrets file, or reach a machine this one must never reach. Claude sees the reason and asks you instead.
3. **A rule outside Claude.** The one that really holds is on the network: a Tailscale access policy (`tailscale-acl.example.hujson`) that makes it impossible for a work machine to connect to a personal one, whatever any program on it tries.

Deny rules in `settings.json` (the `permissions.deny` list) are worth having as well, but they match the text of a command, so they are easy to get around by accident. `Bash(rm -rf *onedrive*)` does not catch `rm -r`, `find ~/onedrive -delete`, or `cd ~/onedrive && rm -rf old`. `Read(~/.secrets.env)` stops Claude's file reader, but not `cat ~/.secrets.env` in a shell. Treat them as a second layer.

## Files

| File | What it is |
|---|---|
| `settings.example.json` | Deny rules, the `guard-commands` and `require-jsub` hooks on every Bash command, and a SessionStart hook that runs `guards/vm-health --hook` (memory, disk, open sessions, and the layout check's serious count) |
| `guard-commands` | The PreToolUse hook. Set the synced folders, the secrets file and the blocked hosts at the top |
| `../bunya/require-jsub` | A second PreToolUse hook, for cluster users: blocks `sbatch` sent over ssh, so every job goes through `jsub`, which checks it first |
| `tailscale-acl.example.hujson` | A minimal Tailscale policy: `tag:work` machines cannot reach `tag:personal` ones |

Merge what you need into `~/.claude/settings.json`; don't replace the file. Claude Code's documentation lists the full permission and hook syntax. Test the hook after installing it: ask Claude to run `ls ~/onedrive` (allowed) and `rm -r ~/onedrive/test` (refused).

`guard-commands` is a check on what Claude types, so a determined script could still get around it. It catches the ordinary mistakes, which are the ones that happen.
