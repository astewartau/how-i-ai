# Settings

Rules that must never be broken go in three places, because each catches what the others miss:

1. **A line in `CLAUDE.md`**, so Claude knows the rule and why it exists. Followed most of the time.
2. **A check that runs before every command.** `guard-commands` is a Claude Code hook (PreToolUse) that looks at each shell command before it runs. It refuses only what must never happen: reading the secrets file. Deleting and moving follow the person's approval in the conversation; cloud storage keeps its own trash. A guard should never fire on a harmless command; fix any false alarm the same day. `guard-writes` does the same for where files are written (below).
3. **A rule outside Claude.** The one that really holds is on the network: a Tailscale access policy (`tailscale-acl.example.hujson`) that makes it impossible for a work machine to connect to a personal one, whatever any program on it tries.

Deny rules in `settings.json` (the `permissions.deny` list) are the one place for machines this one must never reach. They match the text of a command, so they are easy to get around by accident: `Bash(*ssh *nas*)` does not catch `scp file nas:` or an ssh alias with another name, so list the host name, its IP address and each ssh alias. `Read(~/.secrets.env)` stops Claude's file reader, but not `cat ~/.secrets.env` in a shell (`guard-commands` catches that). The network policy in point 3 is what really holds.

## Files

| File | What it is |
|---|---|
| `settings.example.json` | Deny rules, the `guard-commands` and `require-jsub` hooks on every Bash command, the `guard-writes` hook on every write, and a SessionStart hook that runs `guards/vm-health --hook` (memory, disk, and the layout check's serious count) |
| `guard-commands` | The PreToolUse hook for commands (Python). The secrets file is set at the top |
| `guard-writes` | The PreToolUse hook for where files go (Write, Edit, MultiEdit, NotebookEdit and Bash). Reads `ROOTS`, `GROUP_ROOTS`, `WRITE_ALLOWED` and `GUARD_WRITES_MODE` from the layout config (`layout/layout-conf` finds it) |
| `shellwords.py` | The shell parsing the three hooks share: words, quotes, comments and heredocs |
| `../bunya/require-jsub` | A second PreToolUse hook, for cluster users: in the command sent to the cluster over ssh, it blocks `sbatch`, so every job goes through `jsub`, which checks it first, and `srun`/`salloc` on the `gpu_viz` partition or the `viz` QoS |
| `tailscale-acl.example.hujson` | A minimal Tailscale policy: `tag:work` machines cannot reach `tag:personal` ones |

Merge what you need into `~/.claude/settings.json`; don't replace the file. Claude Code's documentation lists the full permission and hook syntax. Test after installing: ask Claude to run `ssh <a blocked host>` (refused by the deny rules) and `ssh <an allowed host> true` (allowed).

`guard-commands` is a check on what Claude types, so a determined script could still get around it. It catches the ordinary mistakes, which are the ones that happen. A command reads the secrets file when one of its words is a reader (`cat`, `grep`, `/bin/cat`, ...) and another names the file, or when it redirects input from it. Heredoc bodies, comments and quoted text are text, so a message, a search or a doc can name the file; a quoted word still counts when it is the file's full path, and a double-quoted `$(...)` is read as a command. Writing to the file and `wc -l` are allowed. Sourcing the file is allowed, because scripts need the values, so a sourced value can still be echoed; `bash -c '...'` and a script file the command runs aren't looked at either.

## guard-writes

Only you keep things outside the layout (`RULES.md`, "Where Claude may write"). `guard-writes` looks at the path of every file Claude is about to write and decides:

| Where | Answer |
|---|---|
| The layout of each root in `ROOTS` and `GROUP_ROOTS` (the root's README, project READMEs, dated work and data folders, `env/`, `previews/`), a place in `WRITE_ALLOWED` (`layout/example.conf`), the session scratchpad, Claude's own folders, tool caches in home | allowed |
| `/tmp` outside the scratchpad | refused: temporary files go in the scratchpad, large ones in the work folder's `tmp/` |
| A dated work folder with no README yet, including a `cp`, `mv`, `rsync`, `install` or `ln` that makes the folder itself, also by copying into `work/` (unless the same command writes its README, or the folder copied or moved has one) | refused: README first |
| The layout config (by any path, including where it really lives), Claude's `settings.json` | a permission prompt: only you change those |
| Anywhere else: home, Downloads, Desktop, the start folder, the code folder outside a repo, undated scratch, the top of home on another machine (`scp file host:`) | a permission prompt, with where the file should go |

The prompt is the override: you can approve one write, and Claude cannot answer its own prompt. For a place Claude should always be able to write, add it to `WRITE_ALLOWED` yourself.

`GUARD_WRITES_MODE` in the layout config changes what a prompt becomes. Allowed and refused writes are the same in every mode.

| Mode | The layout config, Claude's settings | Anywhere else |
|---|---|---|
| `ask` (default) | a permission prompt | a permission prompt |
| `deny` | refused | refused |
| `log` | a permission prompt | allowed and logged; the layout check reports what ends up loose |

With no layout config on the machine, the hook allows everything. Each decision is appended to `~/.local/state/guard-writes.log` (time, tool, decision, path, why), which the weekly tidy-up reads; `vm-cleanup`'s daily run keeps its last 30 days.

In a Bash command it reads only targets whose meaning is plain: redirections (`>`, `>>`, `&>`, `>& file`), `tee`, the last argument of `cp`, `mv`, `rsync`, `install`, `ln` and `scp`, or their `-t DIR` (into an existing folder, judged at `<folder>/<name of each source>`; an `scp`/`rsync` to the top of a remote home asks), `mkdir`, `touch`, `install -d`, `curl -o` and `wget -O`. It skips option values (`mkdir -m 700`, `touch -d ...`), follows `cd` (after `cd -` the folder is unknown, so relative targets are skipped), and skips heredoc bodies and comments. A target that holds a variable, `$(...)` or a glob is skipped, never guessed. If a command can't be parsed, the hook allows it and logs `parse-error`: a bug in the guard must never block work.

**What it can't catch.** Anything a program decides by itself: `tar` and `unzip` extraction, `git clone`, `dd`, `curl -O`, `wget` without `-O`, venvs, `jupyter nbconvert`, `bash -c '...'`, `python script.py`, `python -c "open(...)"`, `bash run.sh`, `make`, `cargo` and package managers (fine: build outputs go to their own targets), `find -exec`, `xargs`, `eval`, `sed -i` on existing files, a tool's default output folder (the Playwright browser MCP writes `.playwright-mcp/` into the folder Claude started in unless given `--output-dir`), MCP tools that write files, a subshell's `cd` (it is treated as lasting), an option after the destination of `cp`, `mv`, `rsync` or `scp` (`rsync -a src/ dst/ --exclude x` takes `x` as the target), `ln -s target` with one operand (it links into the current folder), and commands run on another machine through `ssh host '...'`. The layout check catches what gets past it.

**Install.** Add the `Write|Edit|MultiEdit|NotebookEdit|Bash` entry from `settings.example.json`. The hook asks before any write to the layout config, so it needs no deny rule. Before relying on it, test that `ask` shows a prompt in every permission mode you use (default, auto, bypass); if a mode skips the prompt, set `GUARD_WRITES_MODE=deny` on that machine. A quick test: ask Claude to write `~/test-guard.txt` (a prompt), `/tmp/x` (refused) and a file in a work folder (allowed), then read the log.
