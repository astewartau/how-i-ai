# Always on

This part is optional, and separate from the files and layout. It's what lets me work from my phone.

## Claude Remote Control

`claude remote-control` connects a machine to the Claude app, so you can start a session on that machine from your phone or claude.ai, follow it, and answer its questions. The session keeps running on the machine after you put the phone away.

I run it as a systemd user service on an always-on work VM, on a home server, and on my laptop when I need it. A unit file is in [`remote/claude-remote-control.service`](../remote/claude-remote-control.service).

Notes:

- The service starts Claude in one folder (I use `~/code`). Claude must have accepted the trust prompt for that folder once, or the service fails to start.
- Restarting the service ends every session running under it.
- An always-on machine with many sessions can run out of memory or disk. See "Guards" below.

## Guards

My work VM once stopped responding for two and a half hours: 16 Remote Control sessions with their agents, dev servers and browsers had used up its memory. Since then it runs a few small guards, in [`guards/`](../guards/) (setup steps in [`guards/README.md`](../guards/README.md)):

- **A memory cap** on everything my user runs (a systemd slice), so the machine stays reachable over SSH when sessions use too much.
- **earlyoom**, which ends the largest Claude, node, browser or Python process first when memory runs out.
- **`vm-health`**: memory, disk, open sessions and leftover processes. Its `--hook` form runs at the start of every session, so Claude sees the numbers (and the layout check's serious count) before it starts anything heavy, and starts the fixes below when a limit is passed.
- **`vm-cleanup`** (hourly): frees disk without losing anything that can't be rebuilt: idle build folders, merged worktrees, old container images, and caches when the disk is nearly full. It lists what it would not delete for me to decide.
- **`reap-orphans`** (hourly): ends processes whose Claude session has gone and that have sat idle for hours.
- **`buildq`**: lets only two heavy builds run at once; the rest wait their turn.

I also ask Claude to stop the dev servers and browsers it starts once it is done with them.

## Tailscale

Tailscale puts your machines on one private network, so each can reach the others by SSH from anywhere. A session on my work VM can copy results straight to my laptop, and I can open web pages it serves from any of my devices.

Write down in `CLAUDE.md` which machines may connect to which. For example, a work machine should never connect to a machine that holds personal data. Enforce that in Tailscale's access policy as well ([`settings/tailscale-acl.example.hujson`](../settings/tailscale-acl.example.hujson)): it is the one rule no program on the work machine can get around.

Tailscale can also publish a page to the internet (Funnel). Keep that off for any machine that holds research data.

## Secrets

- API keys live in `~/.secrets.env` (mode 600), sourced by `~/.bashrc`. Never print them or commit them.
- To give Claude a new key without pasting it into the chat, I use a one-time form served on my private network: I paste the key into the form in my browser, and it is written straight to the secrets file. Ask Claude to build one for you if you need it; the key then never appears in the chat history.
