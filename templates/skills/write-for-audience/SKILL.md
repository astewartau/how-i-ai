---
name: write-for-audience
description: Before writing anything someone else will read (an email, a report or summary of results, slides or a talk, an abstract, a paper, a grant section, a README for others, or a report back to the person after a long task), step back and decide what that reader needs, instead of passing on whatever is in context. Ask or state your audience assumptions; explain every claim clearly or leave it out. Use every time, and check the draft against it before showing it.
---

# Write for the audience

After a long session the context is full of source material: handovers, agent reports, logs, tables, the order things happened in. A draft written straight from it copies that structure, and it gives each topic weight by how much space the topic took up, whether or not the reader cares. This is the PhD student lost in the weeds, unable to zoom out. Choosing what goes in has to be an active decision, made for the reader.

## 1. Step back before drafting

1. **Who reads it, and what will they do with it?** Decide, approve, act, cite, learn? What do they already know?
2. **What question does this answer for them?** Write the answer in one sentence. If you can't, you aren't ready to draft.
3. **What's the story?** Usually: the question, what we did, whether it can be trusted, the answer, and what it means for them. That isn't the order things happened in, the task list or the structure of the source notes.
4. **What goes in?** For each thing in context, ask whether it changes the reader's answer or decision. If it doesn't, leave it out: fixed bugs, detours, tooling, internal checks that changed nothing. Keep them ready in case someone asks.
5. **What will they ask first?** Answer it briefly: coverage (all of the data?), how things were chosen, known confounds. A careful reader asks these before anything else.
6. **Assume the reader is forgetful.** They don't remember the last meeting, the earlier paragraph or what a label stands for. When you refer back to a result, restate what it was in a few words. Define a measure where it first matters. Say why a check was done, not just that it was.
7. **If you're unsure what they care about, ask.** Otherwise state your assumptions when you show the draft: who you took the reader to be, what you took them to care about, and what you left out because of it. Make the choice visible so it can be corrected.

## 2. Check every claim

8. **Explain it or leave it out.** Every factual statement is either explained clearly enough for the reader to follow and trust (with values where they help) or not brought up at all. There's no half way: a claim mentioned but not supported ("reproduces part of the effect") is worse than silence.
9. **Be specific with results.** Where a number carries the point, give the actual value ("2.1 % against 2.2 % for a rescan"), not words like "faithful" or "most", and not derived figures that don't map onto the measurement (a ratio of two medians called "60 % of the effect"). If a clearer way to say it exists, use that.
10. **Pitch it at the right level.** If supporting a statement would mean going into detail the reader doesn't care about, find a way to state it accurately at a higher level, or leave it out.
11. **Is the comparison fair?** If two things differ in more than the one way you mean to test, the comparison doesn't test it. Leave it out and treat that case like the others that have no valid check. Don't keep it with softer wording.
12. **Don't pass on phrasing unchecked.** Wording from an agent report, a handover or your own earlier summary gets the same check as anything else.
13. **A task is a means to a question.** If doing an agreed action literally gives an invalid test, say so rather than reporting it as done.

## 3. Size and shape

14. **Size caveats by how much they matter.** One that changes nothing gets a clause; one that could change the answer goes up front.
15. **Fit the medium:**
    - email: one screen, with the answer in the first paragraph;
    - slides: one message per slide;
    - abstract: question, method, result and conclusion, one or two sentences each;
    - report back to the person: the answer first, then only what they need to act on.
16. **Re-read as the reader.** Is the answer near the top? Would they stop and ask "what does this mean?" anywhere? Rewrite that sentence.

## Example

A results email after a simulation study. The first draft followed the meeting's action list: it gave every check in turn, explained a software bug that had since been fixed, and included a validation against a real scan that differed from the simulation in three ways rather than one. The reader needed four things:
- the question: were the real protocols too similar to show a difference?
- what was simulated, and that it covered all the data;
- the one simulation that could be checked fairly, and that it matched;
- the answer, and what it means for collecting new data.

Everything else stayed in the notes.
