---
goal: <required: one or two lines: what this work is for>
status: <required: active | waiting | parked | done | abandoned>
updated: <required: YYYY-MM-DD, the last time anything here changed>
kind: <required: throwaway | consequential (consequential if any output is publishable or backs a figure)>
backup: <where the promoted results are kept: RDM path, OneDrive folder or GitHub repo; needed once kind is consequential and status is done>
inputs: <optional: data/ folders of this project, or other projects' data by full path>
code: <optional: repo@commit, and the scripts here that ran>
outputs: <optional: what this produces, where in this folder>
run: <optional: how to reproduce the outputs, normally `./run.sh`; it writes job IDs and the code commit to logs/>
owner: <optional: who works here, so others leave it alone (other sessions may still add to Before finishing)>
claude: <the account and session that last worked here: the whole line is the output of `~/code/how-i-ai/guards/claude-whoami --title "<session title>"` (without a title it says `title not recorded`); refresh it the first time a session writes here, unless it is an agent working from a brief>
permissions: <optional: only if it differs from the project's: preset, then answers that differ>
---
# <YYYY-MM-DD-slug>

<Anything else worth knowing: how to rerun it, what is left. Temporary files go in tmp/ here; finish-work deletes it.>

## Findings

<What this work found, in plain words with the numbers that carry it and where the figures and tables are. Negative results too: what was tried and didn't work, and why.>

## Before finishing

<Steps the session that finishes this work must do; any session may add one. One line each: the step, why, and `from:` the adding session's claude-whoami line. finish-work does or answers each and deletes this section. Delete this placeholder while the list is empty.>

