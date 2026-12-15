# Data permissions

What may happen to each dataset: whether Claude may see its personal information and view its images, who it may be shared with, whether it may go in private online spaces, and what may be published. The short rule is in [`RULES.md`](../RULES.md), "Data permissions"; this page holds the questions and the presets. They apply to research data: datasets and results derived from them. A project or folder with no research data (a talk, a grant application, admin notes) needs none of this and has no `permissions:` line.

## General rules

- **Storage.** Any dataset may be kept on any of the person's work machines (including their synced work folders), the cluster and its research storage, and moved between them over their private network. That is neither sharing nor publishing. The person's own file names any machine work data must never reach. Files and folders get no permission management: personal folders need nothing, and a group folder (shared project space) is open to the group. Data the group may not see (Q3 isn't `yes`) stays out of group folders (shared project space), unless it sits in a folder there that only its owner can open, set once by hand for that data.
- **Viewing and analysing.** Q2 is about Claude viewing the images: opening or rendering them to look at. Analysing them by script (quantitative QC, measurements, statistics) is always allowed for data Claude may work with, and its results may be shown in the chat when they hold nothing personal.
- **Private online spaces** (Q5): a private repository, a private OSF project or a private Hugging Face dataset that only the person and the people Q3 and Q4 allow can open. Uploading to any other online service counts as publishing, and so does making a private space public.
- Nothing personal is published or shown in the chat unless the dataset's answers allow it.
- Volumes never go in git. A few example images per paper may go in a repo when Q10 allows it.
- New data whose permissions aren't written down: Claude asks the person which preset applies, and any `ask` answers, before working with it beyond scripts that strip personal information. Until then the strictest answers hold: Claude sees no personal information and views no images, and nothing is shared or published.

**Personal information** is anything that could tell someone who a person is: names, initials, dates of birth, exact scan dates, addresses, hospital or Medicare numbers, the IDs a hospital or biobank uses, and faces (a 3D head volume can be rendered to a face). Codes the study assigns (`S017`) are not personal information; the key linking them to people is.

## The questions

Answers are `yes`, `no` or `ask`. `ask` means the person answers it for each dataset, and it counts as no until they do.

| | Question |
|---|---|
| Q1 | May Claude see personal information? |
| Q2 | May Claude view the images (open or render them to look at)? |
| Q3 | May it be shared with others in the group? |
| Q4 | May it be shared with collaborators outside the group? |
| Q5 | May it go in private online spaces (private repositories, private OSF projects or Hugging Face datasets)? |
| Q6 | May the raw data be published? |
| Q7 | May derived volumes or maps be published? |
| Q8 | May derived quantitative data be published (statistics, per subject or per group)? |
| Q9 | May models trained on it be published? |
| Q10 | May a few example images appear in papers? |
| Q11 | May personal information be published? |
| Q12 | Must it be anonymised before it is shared outside the group or published? |
| Q13 | What does anonymisation mean for this dataset (defacing, stripping headers, dates to ages, IDs to study codes)? Per dataset; no preset. |
| Q14 | Who must agree before anything is published: no one, the person, or the provider? |
| Q15 | Any required acknowledgement or deletion date? Per dataset; no preset. |

## Presets

Most datasets match one of four presets. `–` means the question doesn't apply: the dataset holds no personal information, or nothing from it is published.

| | Open access | Derived only | Group only | Ethics-approved patient data |
|---|---|---|---|---|
| Q1 see personal information | – | – | no | no |
| Q2 view images | yes | yes | yes | yes |
| Q3 share in the group | yes | yes | yes | yes |
| Q4 share outside the group | yes | yes | no | no |
| Q5 private online spaces | yes | yes | no | no |
| Q6 publish raw data | yes | no | no | no |
| Q7 publish derived volumes | yes | yes | no | no |
| Q8 publish derived numbers | yes | yes | no | yes |
| Q9 publish trained models | yes | yes | no | ask |
| Q10 example images in papers | yes | yes | no | yes |
| Q11 publish personal information | – | – | no | no |
| Q12 anonymise first | no | no | yes | yes |
| Q14 who agrees | no one | no one | the provider | the person |

- **Open access**: public data (OpenNeuro, data published with a paper under an open licence), and synthetic or simulated data.
- **Derived only**: the raw data may not be published, and everything else is free: a challenge dataset whose agreement stops redistribution of the files, or a study whose raw data waits for its paper. It may be shared with anyone and kept in private online spaces; anything derived may be published.
- **Group only**: data a provider or collaborator shared for the group's work, such as patient sets for method development or a site's test scans. Claude may view and analyse it, and the group may share it; nothing goes outside the group, into private online spaces or into a publication without that provider's permission for that dataset.
- **Ethics-approved patient data**: data collected under an ethics approval or released by a biobank. Per-subject results with study codes and a few example images may be published with the paper. The approval and the access terms set the rest; a biobank whose terms ask that images not be viewed is `Q2 no`.

## In a README

The README of a folder that holds research data has one line: the preset, then any answers that differ, then Q13 and Q15 when known, separated by `;`. Usually that is the project README, and its line covers everything in the project.

```
permissions: open access
permissions: derived only; Q1 no, Q12 yes, Q14 the person; Q13 IDs to study codes
permissions: group only; Q15 acknowledge the provider
permissions: ethics-approved patient data; Q2 no, Q8 group statistics only; Q13 IDs to study codes
permissions: ask (data agreement being checked)
```

`ask` in place of a preset means the preset isn't decided: the strictest answers hold. A work or data folder has its own line only when its data differs from the project's. A project or folder that holds no research data has no line. A `data/` folder always holds research data, so it always has a line, its own or its project's.

Data the group may not see (Q3 isn't `yes`) stays out of group folders (shared project space), unless it sits in a folder there that only its owner can open, set once by hand for that data. `check-layout.sh` reports such a folder in a root listed in `GROUP_ROOTS` as `not-for-group` (the `ask` preset, an unrecognised line, or `Q3 no` or `Q3 ask` after the preset), a `data/` folder with no line of its own or from its project as `no-permissions`, and a line that doesn't start with a preset or `ask` as `unknown-permissions` (it counts as `ask`). A missing line is not a finding by itself.

For new data, [`templates/data-permissions.md`](../templates/data-permissions.md) is the short list to go through with the person.
