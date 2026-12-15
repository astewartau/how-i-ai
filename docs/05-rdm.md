# RDM

*Layer: UQ and lab.*

UQ's Research Data Manager (RDM) collections are long-term storage for research data. On Bunya they appear under `/QRISdata/Qxxxx`, mounted when first accessed. Access comes from membership of the collection.

## Rules I give Claude

- **Each collection is for its own research project only.** It holds material related to that project: its data, research code, results and figures, and its research documents (proposals, grants, manuscripts, presentations). Not unrelated material, and never Claude or system material: no `CLAUDE.md`, memory, session transcripts, logs, dumps, settings, handover notes or machine backups. Each person manages their own contributions: a group collection is not theirs (or Claude's) to reorganise. Before archiving an item, name the collection's project and check the item belongs to it; if it doesn't, ask. System material belongs in a private git repo or the documents folder.
- **RDM is a write-once archive.** Never submit jobs from it, stream from it, or write job output or logs to it. Stage inputs to scratch once, in a job, and write results back once.
- **Pack before writing.** Don't rsync file trees into RDM or unpack archives there.
- **One dated folder per item, with the README outside the archives.** Each item goes in `<area>/YYYY-MM-DD-slug/` with a `README.md` (what, source, date, permissions if they differ from the project's, how it is split, how to restore), a `CONTENTS.txt` file list (`tar -tvf`), `SHA256SUMS`, and the archives. Archives are chunked so parts can be restored alone: one per subject or session, or one for the whole item if it is under about 10 GB. Plain `tar` for data that is already compressed, `tar.gz` for data that compresses well. Verify the checksums on the RDM copy.
- **DICOMs and other many-small-file data are always archived, normally one archive per subject.** No loose DICOMs and no folders of thousands of small files: collections have file-count limits. A per-subject archive beats one big archive of everything, which has to be read whole to restore one subject. Keep archives, not extracted copies: once an archive is checked to hold every file (by checksum), the extracted folder goes.
- **Why outside:** a tar has no index, so reading one file means reading through the archive, and a file that has gone to tape is recalled whole before anything can be read. A README and a file list next to the archive can be read at once.
- **Copies to and from RDM run in a job**, never on a login node.
- **Tape recall.** Some collections keep files on tape. A file that shows 0 or 512 bytes on disk (`ls -salh`) is on tape. Before a big job array, recall the inputs in a small job first (`/usr/local/bin/recall_medici <path>`, at most 4 at a time), then requeue anything that still fails.
- **Data permissions apply on RDM too** (`RULES.md`, "Data permissions"): the project README's `permissions:` line names the dataset's preset and answers, including Q3, whether it may sit anywhere but the cluster and RDM. Putting data on RDM is storage, not publishing.
- **Precious results go to RDM.** Scratch is purged after 90 days idle. A consequential result is promoted to a project's `data/` folder, then archived to RDM, with the RDM path recorded in both READMEs.

## What to write in your own (private) guide

Keep a table of the collections you use: the collection name, its `Qxxxx` path, what it holds, and any rules specific to it (for example, data that must never be published, or a site map that must stay private). That table belongs in a private file, such as your own Bunya guide: collection names and contents don't go in a public repo.
