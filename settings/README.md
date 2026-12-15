# Settings

Rules that must never be broken go in three places, because each catches what the others miss:

1. **A line in `CLAUDE.md`**, so Claude knows the rule and why it exists. Followed most of the time.
2. **A check that runs before every command.** `guard-commands` is a Claude Code hook (PreToolUse) that looks at each shell command before it runs. It refuses only what must never happen: reading the secrets file, and reaching a machine this one must never reach (`BLOCKED_HOSTS` in the machine's layout config). Deleting and moving follow the person's approval in the conversation; cloud storage keeps its own trash. A guard should never fire on a read; fix any false alarm the same day. `guard-writes` does the same for where files are written (below).
3. **A rule outside Claude.** The one that really holds is on the network: a Tailscale access policy (`tailscale-acl.example.hujson`) that makes it impossible for a work machine to connect to a personal one, whatever any program on it tries.

Deny rules in `settings.json` (the `permissions.deny` list) are worth having as well, but they match the text of a command, so they are easy to get around by accident. `Bash(rm -rf *onedrive*)` does not catch `rm -r`, `find ~/onedrive -delete`, or `cd ~/onedrive && rm -rf old`. `Read(~/.secrets.env)` stops Claude's file reader, but not `cat ~/.secrets.env` in a shell. Treat them as a second layer.

## Files

| File | What it is |
|---|---|
| `settings.example.json` | Deny rules, the `guard-commands` and `require-jsub` hooks on every Bash command, the `guard-writes` hook on every write, and a SessionStart hook that runs `guards/vm-health --hook` (memory, disk, open sessions, and the layout check's serious count) |
| `guard-commands` | The PreToolUse hook for commands. The secrets file is set at the top; the blocked hosts come from `BLOCKED_HOSTS` in the machine's layout config |
| `guard-writes` | The PreToolUse hook for where files go (Write, Edit, MultiEdit, NotebookEdit and Bash). Reads `WRITE_ALLOWED` from the layout config |
| `../bunya/require-jsub` | A second PreToolUse hook, for cluster users: blocks `sbatch` sent over ssh, so every job goes through `jsub`, which checks it first |
| `tailscale-acl.example.hujson` | A minimal Tailscale policy: `tag:work` machines cannot reach `tag:personal` ones |

Merge what you need into `~/.claude/settings.json`; don't replace the file. Claude Code's documentation lists the full permission and hook syntax. Test the hook after installing it: ask Claude to run `ssh <a blocked host>` (refused) and `ssh <an allowed host> true` (allowed).

`guard-commands` is a check on what Claude types, so a determined script could still get around it. It catches the ordinary mistakes, which are the ones that happen.

## guard-writes

Only you keep things outside the layout (`RULES.md`, "Where Claude may write"). `guard-writes` looks at the path of every file Claude is about to write and decides:

| Where | Answer |
|---|---|
| A place in `WRITE_ALLOWED` (the layout config, `layout/example.conf`), the session scratchpad, Claude's own folders, tool caches in home | allowed |
| `/tmp` outside the scratchpad | refused: temporary files go in the scratchpad, large ones in `scratch-large/YYYY-MM-DD-slug/` |
| A dated work folder with no README yet (unless the same command writes it) | refused: README first |
| The layout config, this hook, Claude's `settings.json` | a permission prompt: only you change those |
| Anywhere else: home, Downloads, Desktop, the start folder, the code folder outside a repo, undated scratch | a permission prompt, with where the file should go. `GUARD_WRITES_MODE=deny` refuses instead |

The prompt is the override: you can approve one write, and Claude cannot answer its own prompt. For a place Claude should always be able to write, add it to `WRITE_ALLOWED` yourself; there are no dated exceptions. With no layout config on the machine, the hook allows everything. Each decision is appended to `~/.local/state/guard-writes.log` (time, tool, decision, path, why), which the weekly tidy-up reads.

In a Bash command it reads only targets whose meaning is plain: redirections (`>`, `>>`, `&>`), `tee`, the destination of `cp`, `mv`, `install`, `ln`, `rsync` and `scp` (an `scp`/`rsync` to the top of a remote home asks), `mkdir`, `touch`, `dd of=`, `curl -o`/`-O`, `wget`, `tar` and `unzip` extraction folders, `git clone`, `python -m venv`, `uv venv`, `virtualenv`, `jupyter nbconvert` (whose default output is beside the notebook) and `bash -c '...'`. It follows `cd`, and skips heredoc bodies and comments. A target that holds a variable, `$(...)` or a glob is skipped, never guessed. If a command can't be parsed, the hook allows it and logs `parse-error`: a bug in the guard must never block work.

**What it can't catch.** Anything a program decides by itself: `python script.py`, `python -c "open(...)"`, `bash run.sh`, `make`, `cargo` and package managers (fine: build outputs go to their own targets), `find -exec`, `xargs`, `eval`, `sed -i` on existing files, a tool's default output folder (the Playwright browser MCP writes `.playwright-mcp/` into the folder Claude started in unless given `--output-dir`), MCP tools that write files, a subshell's `cd` (it is treated as lasting), and commands run on another machine through `ssh host '...'`. The layout check catches what gets past it.

**Install.** Add the `Write|Edit|MultiEdit|NotebookEdit|Bash` entry from `settings.example.json`, and deny rules `Edit(~/.config/work-layout/**)` and `Write(~/.config/work-layout/**)`. Before relying on it, test that `ask` shows a prompt in every permission mode you use (default, auto, bypass); if a mode skips the prompt, set `GUARD_WRITES_MODE=deny` on that machine. A quick test: ask Claude to write `~/test-guard.txt` (a prompt), `/tmp/x` (refused) and a file in a work folder (allowed), then read the log.
