# How I AI

How I set up my computers and files so that Claude Code can do a large share of my research work: software development, HPC jobs on Bunya, data management and admin. Written for my research group at UQ, and usable by anyone.

> **To use it:** open Claude Code and say
> *"Read https://github.com/astewartau/how-i-ai and help me set this up. Start with SETUP.md."*
>
> Claude will ask you questions, look through what is on your machines, and agree a plan with you for reorganising your files. It moves things in batches you approve, keeps a log so any move can be undone, and sets up only the parts you want. Expect it to take a few sessions.

## The idea

Claude does good work when it knows where things are, what they are for and what the rules are. Every new session starts knowing nothing, so I write that knowledge down once, in plain markdown files, in places Claude always looks:

1. **One short `CLAUDE.md`** that every session reads: which machines I have and what each is for, where code, data, documents and notes live, and the few rules that must never bend.
2. **A documented place for everything.** Code, analyses, data, environments, documents and notes each have one place, the same on every machine and on Bunya. Every analysis and every data copy gets a dated folder with a README saying what it is, where it came from, whether it is finished and where it is backed up.
3. **Guides read only when needed**, such as a Bunya user guide with RCC's rules, and **skills** (saved routines) for jobs I repeat.

Because everything is documented, any session, even a brand new one, understands whatever it comes across in its full context. It can use it, build on it, add to it or put something new in the right place, without me explaining anything.

On top of that, optional and independent of the above:

4. **Always on:** Claude Remote Control on an always-on machine, so I can start and follow sessions from my phone; Tailscale to connect my machines.
5. **Dictation:** I talk to Claude more than I type. Spoken prompts carry much more context.

## What's here

| Path | What it is |
|---|---|
| [`SETUP.md`](SETUP.md) | Instructions for Claude: how to set this up for a new person, step by step |
| [`docs/`](docs/) | The reasoning and details behind each part |
| [`templates/`](templates/) | `CLAUDE.md` templates, README templates, a notes-vault conventions file, example skills |
| [`layout/`](layout/) | The folder layout rules and a read-only check script |
| [`bunya/`](bunya/) | Working with UQ's Bunya cluster through Claude: login helper, RCC rules, job template, environment settings |
| [`remote/`](remote/) | Running Claude Remote Control as an always-on service |
| [`settings/`](settings/) | Example Claude Code settings: deny rules for things that must never happen |

## Docs

1. [Principles](docs/01-principles.md): why this works, and what I learned the hard way
2. [CLAUDE.md](docs/02-claude-md.md): what goes in it, and what stays out
3. [Folder layout](docs/03-folder-layout.md): a documented place for everything
4. [Bunya](docs/04-bunya.md): letting Claude run HPC work within RCC's rules
5. [RDM](docs/05-rdm.md): research data on UQ's RDM
6. [Always on](docs/06-always-on.md): Remote Control, Tailscale, secrets
7. [Notes vault](docs/07-notes-vault.md): notes and a to-do list Claude can keep current
8. [Skills](docs/08-skills.md): routines I use every day

## This is my setup

It describes how I work. Take what's useful and change the rest. If you find a better way, or something here is wrong, please contribute (see [CONTRIBUTING.md](CONTRIBUTING.md)). If the group finds parts worth standardising, such as the Bunya guide or the README fields, this is a place to agree on them.

Ashley Stewart
