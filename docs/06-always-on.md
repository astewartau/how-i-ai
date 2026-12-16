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

Many Remote Control sessions with their agents, dev servers and browsers can use up a machine's memory until it stops responding, even over SSH. So my work VM runs a few small guards, in [`guards/`](../guards/): a memory cap on everything my user runs, earlyoom, a health check at the start of every session (`vm-health --hook`, which also starts the cleanup when a limit is passed), a daily disk cleanup, an hourly reaper of processes left by finished sessions, and a queue for heavy builds. What each does and how to set it up is in [`guards/README.md`](../guards/README.md).

I also ask Claude to stop the dev servers and browsers it starts once it is done with them.

## Tailscale

Tailscale puts your machines on one private network, so each can reach the others by SSH from anywhere. A session on my work VM can copy results straight to my laptop, and I can open web pages it serves from any of my devices.

Write down in `MY-COMPUTERS.md` which machines may connect to which. For example, a work machine should never connect to a machine that holds personal data. Enforce that in Tailscale's access policy as well ([`settings/tailscale-acl.example.hujson`](../settings/tailscale-acl.example.hujson)): it is the one rule no program on the work machine can get around.

Tailscale can also serve a machine's web pages to your other devices (`tailscale serve`), which is how I look at previews and result pages from my phone; see [Optional extras](11-extras.md). It can also publish a page to the internet (Funnel). Keep that off for any machine that holds research data.

## Secrets

API keys live in `~/.secrets.env` (mode 600), sourced by `~/.bashrc` (the rule is in `RULES.md`). To give Claude a new key without pasting it into the chat, see the one-time page in [Optional extras](11-extras.md).
