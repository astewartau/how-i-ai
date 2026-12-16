# Principles

## Write it down once, where Claude looks

A Claude session starts with no memory of the last one. Anything it needs to know, it either reads from a file or has to be told. So whenever I find myself explaining the same thing twice, it goes into a markdown file instead: where things are, how a tool works, a rule, a mistake to avoid.

Claude Code also writes down what it learns as it goes (its memory files). That helps, but the facts that everything else depends on, such as where things live and the rules, are worth writing deliberately.

## A documented place for everything

The biggest gain came from making my file system predictable and documented:

- every kind of thing has one place (code, analyses, data, environments, documents, notes);
- the layout is the same on every machine that does work, including Bunya;
- every analysis and every data copy has a README that says what it is, where it came from, whether it is finished and where it is backed up;
- `RULES.md` and the person's own files (`MY-COMPUTERS.md` and the machine file) describe all of this.

With that in place, a session that has never seen a folder can work out what it is, what it's for and whether it's still in use, and can use it, build on it or add to it. Given a new file, it knows where it belongs. I don't need to explain context at the start of each session.

## Keep the current version, not old copies

When there is a newer, updated version of something, the older copy goes: earlier copies of data, of a repository, of a working folder, of drafts, of figures that later ones replaced. Git keeps the history of code, and the final version of a document is kept where it was sent or published. Old copies cost space, and worse, a later session can't tell which copy is the real one.

Results of an experiment are different. A table of scores from an important run is an outcome, not an old copy, even after later runs: keep it, small, with its README. What doesn't need keeping is a whole copy of the data or code as it was at that point in time.

When a piece of work finishes, keep three things: the final version, the code that made it (in git), and the inputs needed to make it again. If you return to a piece of work, carry on in its folder instead of starting a copy.

## Nothing grows forever

Any file that is only ever added to (a log, a decisions list, a list of notes) gets long, then stale, then ignored, and it costs context in every session that reads it. So every record belongs to something that finishes, or is rewritten rather than appended:

- a work folder holds the log and the decisions of its own piece of work, and they end with it (`finish-work` keeps what matters in the README);
- READMEs, `CLAUDE.md` files and memories describe how things are now. They are rewritten when things change, and each has a size budget;
- no file records history: what changed, when something was added or removed, old names, migration notes or the incident behind a rule. A rule's reason is written as a present fact ("RCC terminates jobs on `gpu_viz`"). History comes from git and the session transcripts, which already keep it. Dates that state a current fact stay: dated folder names, `updated:`, "last checked" on a copied external rule.

A big job across many chats is itself a work folder (see [Running big pieces of work](10-orchestration.md)), and a decision that lasts goes in the file it governs (`RULES.md`, "Files stay small").

## Moving means fixing every reference

When something moves, everything that names it is fixed in the same step (the rule is in `RULES.md`; how to find them is in [Folder layout](03-folder-layout.md), "Moving things"). I don't leave a link at the old path "for now": those links are never removed, and a later session can't tell which path is the real one. If a reference can't be fixed yet, the thing doesn't move yet. Deleting works the same way: every `rm` names the paths it deletes, and what is running is checked first (`RULES.md`, "Moving and deleting").

## Small files loaded always, big files loaded when needed

Everything in `CLAUDE.md` is loaded into every session and every agent, so it costs context every time, and long files are followed less reliably. I keep everything loaded at session start (all `CLAUDE.md` files, their imports and the memory index) within a word budget (`RULES.md`, "Files stay small"), and put detail into guides that are read only when a task needs them (the Bunya guide, for example), with a one-line pointer from `CLAUDE.md`.

## Rules that must never bend go outside the markdown too

A rule in a markdown file is followed most of the time. For things that must never happen (for example, a work machine connecting to a machine that holds personal data), I also put the rule where it is enforced: on the network (a Tailscale access policy), and in a hook that checks every shell command before it runs. Deny rules in Claude Code's settings help too, but they match command text, so `rm -r` slips past a rule written for `rm -rf`. See [`settings/`](../settings/).

## Write the institution's rules where Claude reads them

An agent takes the quickest route it is allowed to. On Bunya, jobs on `gpu_viz`, the partition reserved for interactive desktop sessions, start fastest, so an agent picks it unless a rule it reads says not to, and RCC terminates jobs there. So RCC's rules are copied from their official documentation into my Bunya guide. If a rule matters, it has to be written where the AI will read it.

## Say what each dataset may do

A blanket rule like "research data stays out of the chat" is too strict for most imaging work and too vague for the rest: Claude needs to look at volumes to check them, and what may happen to a dataset depends on where it came from. Open data can go anywhere; a challenge dataset's agreement may only stop the raw data being redistributed; data a collaborator shares for the group's work may go no further without their permission; patient data comes with an ethics approval; a large biobank's terms may not let Claude view the images at all. So each dataset gets answers to the same thirteen questions (may Claude see personal information, view the images; who may it be shared with; may it go in private online spaces; what may be published, and who must agree), five presets cover most datasets, and the README of each project that holds research data names its preset in one `permissions:` line (a talk or a grant application has none). The questions and presets are in [Data permissions](12-data-permissions.md).

## Keep the human decisions with the human

Claude can make a lot of decisions quickly, and some of them aren't its to make: changing a default that users rely on, changing a published method, choosing a study direction. I ask it to present options with a recommendation for those. A big job's README lists what waits on me; a decision, once made, goes in the file it governs.

## Talk more than type

Dictating prompts gives Claude far more context than a typed line: what I want, why, and what I'm unsure about. Brief it the way you'd brief a colleague.
