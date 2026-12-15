---
goal: <one or two lines: what this work is for>
status: <active | waiting | parked | done | abandoned>
updated: <YYYY-MM-DD, the last time anything here changed>
kind: <throwaway | consequential (consequential if any output is publishable or backs a figure)>
backup: <where the promoted results are kept: RDM path, OneDrive folder or GitHub repo; needed once kind is consequential and status is done>
inputs: <optional: data/ folders of this project, or other projects' data by full path>
code: <optional: repo@commit, and the scripts here that ran>
outputs: <optional: what this produces, where in this folder>
run: <optional: how to reproduce the outputs, normally `./run.sh`; it writes job IDs and the code commit to logs/>
owner: <optional: who works here, so others leave it alone>
claude: <optional, if you use more than one account or chat: the Claude account and chat working here now: run `claude-whoami`, add the chat's title in quotes if you can see it; set when a chat starts or takes over this work, not on every edit>
permissions: <optional: only if it differs from the project's: preset, then answers that differ>
---
# <YYYY-MM-DD-slug>

<Anything else worth knowing: how to rerun it, what was found, what is left. Temporary files go in tmp/ here; finish-work deletes it.>

## Sessions

<Optional, with `claude:`; delete this section if you don't use it.>

- <YYYY-MM-DD: account, "chat title", session id: started this work / took over from ... / finished>
