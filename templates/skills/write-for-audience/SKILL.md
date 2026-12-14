---
name: write-for-audience
description: Before writing anything someone else will read (an email, a report or summary of results, slides or a talk, an abstract, a paper, a grant section, a README for others, or a report back to the person after a long task), step back and decide what that reader needs, instead of passing on whatever is in context. Use every time, and check the draft against it before showing it.
---

# Write for the audience

After a long session the context is full of source material: handovers, agent reports, logs, tables, the order things happened in. A draft written straight from it copies that structure, and it gives each topic weight by how much space the topic took up, whether or not the reader cares. This is the PhD student lost in the weeds, unable to zoom out. Choosing what goes in has to be an active decision, made for the reader.

## 1. Step back before drafting

1. **Who reads it, and what will they do with it?** Decide, approve, act, cite, learn? What do they already know?
2. **What question does this answer for them?** Write the answer in one sentence. If you can't, you aren't ready to draft.
3. **What's the story?** Usually: the question, what we did, whether it can be trusted, the answer, and what it means for them. That isn't the order things happened in, the task list or the structure of the source notes.
4. **What goes in?** For each thing in context, ask whether it changes the reader's answer or decision. If it doesn't, leave it out: fixed bugs, detours, tooling, internal checks that changed nothing. Keep them ready in case someone asks.
5. **What will they ask first?** Answer it briefly: coverage (all of the data?), how things were chosen, known confounds. A careful reader asks these before anything else.

## 2. Check every claim

6. **Which number supports this sentence?** Words like "faithful", "most", "reproduces" or "about 60 %" need a number behind them, and the number has to mean what the sentence says.
7. **Is the comparison fair?** If two things differ in more than the one way you mean to test, the comparison doesn't test it. Leave it out and treat that case like the others that have no valid check. Don't keep it with softer wording.
8. **Don't pass on phrasing unchecked.** Wording from an agent report, a handover or your own earlier summary gets the same check as anything else.
9. **A task is a means to a question.** If doing an agreed action literally gives an invalid test, say so rather than reporting it as done.

## 3. Size and shape

10. **Size caveats by how much they matter.** One that changes nothing gets a clause; one that could change the answer goes up front.
11. **Fit the medium:**
    - email: one screen, with the answer in the first paragraph;
    - slides: one message per slide;
    - abstract: question, method, result and conclusion, one or two sentences each;
    - report back to the person: the answer first, then only what they need to act on.
12. **Re-read as the reader.** Is the answer near the top? Would they stop and ask "what does this mean?" anywhere? Rewrite that sentence.

## Example

A results email after a simulation study. The first draft followed the meeting's action list: it gave every check in turn, explained a software bug that had since been fixed, and included a validation against a real scan that differed from the simulation in three ways rather than one. The reader needed four things:
- the question: were the real protocols too similar to show a difference?
- what was simulated, and that it covered all the data;
- the one simulation that could be checked fairly, and that it matched;
- the answer, and what it means for collecting new data.

Everything else stayed in the notes.
