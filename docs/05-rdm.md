# RDM

UQ's Research Data Manager (RDM) collections are long-term storage for research data. On Bunya they appear under `/QRISdata/Qxxxx`, mounted when first accessed. Access comes from membership of the collection.

## Rules I give Claude

- **RDM is a write-once archive.** Never submit jobs from it, stream from it, or write job output or logs to it. Stage inputs to scratch once, in a job, and write results back once.
- **Pack before writing.** Don't rsync file trees into RDM or unpack archives there. Write one tar per item, with a `SHA256SUMS` file and a README, and verify the checksums after the copy.
- **Copies to and from RDM run in a job**, never on a login node.
- **Tape recall.** Some collections keep files on tape. A file that shows 0 or 512 bytes on disk (`ls -salh`) is on tape. Before a big job array, recall the inputs in a small job first (`/usr/local/bin/recall_medici <path>`, at most 4 at a time), then requeue anything that still fails.
- **Research data stays out of the chat.** Claude summarises data through scripts. It doesn't print or sample record-level data about people unless the data's classification allows it.
- **Precious results go to RDM.** Scratch is purged after 90 days idle. A consequential result is promoted to a project's `data/` folder, then archived to RDM, with the RDM path recorded in both READMEs.

## What to write in your own (private) guide

Keep a table of the collections you use: the collection name, its `Qxxxx` path, what it holds, and any rules specific to it (for example, data that must never be published, or a site map that must stay private). That table belongs in a private file, such as your own Bunya guide: collection names and contents don't go in a public repo.
