# Data permissions

What may happen to each dataset: who may see it, where it may be stored, who it may be shared with, and what may be published. The short rule is in [`RULES.md`](../RULES.md), "Data permissions"; this page holds the questions and the presets.

## General rules

- Uploading data to any online service other than Claude counts as publishing it: a public or private Git host, a data repository, a model hub, a web tool. Storage the dataset's Q3 answer allows (the work machines, including their synced work folders, the cluster and RDM) is not publishing.
- Nothing personal is published or shown in the chat unless the dataset's answers allow it.
- New data whose permissions aren't written down: Claude asks the person which preset applies, and any `ask` answers, before working with it beyond scripts that strip personal information. Until then the strictest answers hold: Claude sees no personal information, and nothing is shared or published.
- Volumes never go in git. A few example images per paper may go in a repo.

**Personal information** is anything that could tell someone who a person is: names, initials, dates of birth, exact scan dates, addresses, hospital or Medicare numbers, the IDs a hospital or biobank uses, and faces (a 3D head volume can be rendered to a face). Codes the study assigns (`S017`) are not personal information; the key linking them to people is.

## The questions

Answers are `yes`, `no` or `ask`. `ask` means the person answers it for each dataset, and it counts as no until they do.

| | Question |
|---|---|
| Q1 | May Claude see personal information? |
| Q2 | May Claude see the images and volumes? |
| Q3 | Where may it be stored: any work machine, or only the cluster and RDM? |
| Q4 | May it be shared with others in the group? |
| Q5 | May it be shared with collaborators outside the group? |
| Q6 | May the raw data be published? |
| Q7 | May derived volumes or maps be published? |
| Q8 | May derived quantitative data be published (statistics, per subject or per group)? |
| Q9 | May models trained on it be published? |
| Q10 | May a few example images appear in papers? |
| Q11 | May personal information be published? |
| Q12 | Must it be anonymised before it is shared outside the group or published? |
| Q13 | What does anonymisation mean for this dataset (defacing, stripping headers, dates to ages, IDs to study codes)? Per dataset; no preset. |
| Q14 | Who must agree before anything is published: no one, the person, or the provider or consortium? |
| Q15 | Any required acknowledgement or deletion date? Per dataset; no preset. |

## Presets

Most datasets match one of four presets. `–` means the dataset holds no personal information.

| | Open access | Derived only | Ethics-approved patient data | Consortium data |
|---|---|---|---|---|
| Q1 see personal information | – | – | no | no |
| Q2 see images and volumes | yes | yes | ask | ask |
| Q3 storage | any | any | ask | ask |
| Q4 share in the group | yes | yes | ask | ask |
| Q5 share outside the group | yes | no | no | no |
| Q6 publish raw data | yes | no | no | no |
| Q7 publish derived volumes | yes | yes | yes | no |
| Q8 publish derived numbers | yes | yes | yes | ask |
| Q9 publish trained models | yes | yes | ask | ask |
| Q10 example images in papers | yes | yes | yes | ask |
| Q11 publish personal information | – | – | no | no |
| Q12 anonymise first | no | no | yes | yes |
| Q14 who agrees | no one | no one | the person | the consortium |

- **Open access**: public data (OpenNeuro, data published with a paper under an open licence), and synthetic or simulated data.
- **Derived only**: data shared under a use agreement that only stops the raw data being redistributed, such as a challenge dataset: anything derived may be published, and the data is otherwise managed like open data.
- **Ethics-approved patient data**: data collected under an ethics approval or released by a biobank. The approval and the access terms set what the `ask` answers are.
- **Consortium data**: data shared within a multi-site consortium. Its agreement decides what may be published, and the consortium approves it first.

## In a README

Each project README has one line: the preset, then any answers that differ, then Q13 and Q15 when known, separated by `;`.

```
permissions: open access
permissions: ethics-approved patient data; Q8 per-subject values with study codes (ethics approval); Q13 IDs to study codes
permissions: consortium data; Q2 yes; Q13 defaced, headers stripped; Q15 acknowledge the consortium
permissions: ask (data agreement being checked)
```

`ask` in place of a preset means the preset isn't decided: the strictest answers hold. A work or data folder has its own line only when its data differs from the project's.

Data whose preset isn't `open access` lives only inside a folder only its owner can open, or in storage whose access list is approved for it (`RULES.md`). `check-layout.sh` reports such a project with no owner-only folder at or above it as `private-open`, and a `permissions:` line that doesn't start with a preset or `ask` as `unknown-permissions`.

For new data, [`templates/data-permissions.md`](../templates/data-permissions.md) is the short list to go through with the person.
