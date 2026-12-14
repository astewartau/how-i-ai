# Always on

This part is optional, and separate from the files and layout. It's what lets me work from my phone.

## Claude Remote Control

`claude remote-control` connects a machine to the Claude app, so you can start a session on that machine from your phone or claude.ai, follow it, and answer its questions. The session keeps running on the machine after you put the phone away.

I run it as a systemd user service on an always-on work VM, on a home server, and on my laptop when I need it. A unit file is in [`remote/claude-remote-control.service`](../remote/claude-remote-control.service).

Notes:

- The service starts Claude in one folder (I use `~/code`). Claude must have accepted the trust prompt for that folder once, or the service fails to start.
- Restarting the service ends every session running under it.
- An always-on machine with many sessions, agents, dev servers and browsers can run out of memory. Put limits in place (a memory cap on your user's processes, swap, and a process that kills the largest offender first), ask Claude to stop the servers and browsers it starts, and check memory and disk at session start with a hook.

## Tailscale

Tailscale puts your machines on one private network, so each can reach the others by SSH from anywhere. A session on my work VM can copy results straight to my laptop, and I can open web pages it serves from any of my devices.

Write down in `CLAUDE.md` which machines may connect to which. For example, a work machine should never connect to a machine that holds personal data, and that rule belongs in settings as a deny rule too. Tailscale's access policy can enforce the same thing on the network side.

Tailscale can also publish a page to the internet (Funnel). Keep that off for any machine that holds research data.

## Secrets

- API keys live in `~/.secrets.env` (mode 600), sourced by `~/.bashrc`. Never print them or commit them.
- To give Claude a new key without pasting it into the chat, I use a one-time form served on my private network: I paste the key into the form in my browser, and it is written straight to the secrets file. Ask Claude to build one for you if you need it; the key then never appears in the chat history.
