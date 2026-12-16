# Data permissions

What may happen to each dataset: whether Claude may see its personal information and view its images, who it may be shared with, whether it may go in private online spaces, and what may be published. The short rule is in [`RULES.md`](../RULES.md), "Data permissions"; this page holds the details, the questions and the presets. They apply to research data: datasets and results derived from them. A project or folder with no research data (a talk, a grant application, admin notes) needs none of this and has no `permissions:` line.

## General rules

- **Storage.** Any dataset may be kept on any of the person's work machines, the cluster and its research storage, and the person's own folders in the institution's synced storage (such as UQ OneDrive, which only the person can open), and moved between them over their private network. That is neither sharing nor publishing. A copy in synced storage sits away from its project, so the `README.md` beside it gives its `permissions:` line. The person's own files name any machine work data must never reach. Personal folders need no file permissions. In a group folder, everything is open to the group unless its permissions say otherwise, so data the group may not see (Q3 isn't `yes`) has its folder closed to the group, `chmod -R go-rwx`, as soon as it is created (`RULES.md`, "Where things go").
- **Previews on the person's tailnet.** A page served only on the person's own tailnet (`tailscale serve`, [Optional extras](11-extras.md)) is the person looking at their own data on their own devices. It is allowed for any dataset, and it is neither sharing nor publishing. Tailscale Funnel, which makes a page public, is never used for research data.
- **Viewing and analysing.** Q2 is about Claude viewing the images: opening or rendering them to look at. Analysing them by script (quantitative QC, measurements, statistics) is always allowed for data Claude may work with, and its results may be shown in the chat when they hold nothing personal.
- **Private online spaces** (Q5): a private repository, a private OSF project or a private Hugging Face dataset that only the person and the people Q3 and Q4 allow can open. Uploading to any other online service counts as publishing, and so does making a private space public. The person's own folders in the institution's synced storage are the exception: they count as storage (above).
- **Personal information** is never published or shown in the chat unless the dataset's answers allow it (Q1 for the chat).
- Volumes never go in git. A few example images per paper may go in a repo when Q10 allows it.
- **New data** whose permissions aren't written down: what is allowed until the person answers is in `RULES.md`, "Data permissions"; [`templates/data-permissions.md`](../templates/data-permissions.md) is the list to go through with them.

**Personal information** is anything that could tell someone who a person is: names, initials, dates of birth, exact scan dates, addresses, hospital or Medicare numbers, the IDs a hospital or biobank uses, and faces (a 3D head volume can be rendered to a face). Codes the study assigns (`S017`) are not personal information; the key linking them to people is.

## The questions

Answers are `yes`, `no` or `ask`, except Q11 to Q13, which take a few words, and Q8, which may (`group statistics only`). `ask` means the person answers it for each dataset, and it counts as no until they do.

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
| Q11 | What anonymisation is needed before it is shared outside the group or published (defacing, stripping headers, dates to ages, IDs to study codes)? `none` if none is needed. |
| Q12 | Who must agree before anything is published: no one, the person, or the provider? |
| Q13 | Any required acknowledgement or deletion date? Per dataset; no preset. |

## Presets

Most datasets match one of five presets. `–` means the question doesn't apply: the dataset holds no personal information. "Per dataset" means the preset needs it, and the README says what it is.

| | Open access | Derived only | Group only | Ethics-approved patient data | Restricted |
|---|---|---|---|---|---|
| Q1 see personal information | – | – | no | no | no |
| Q2 view images | yes | yes | yes | yes | no |
| Q3 share in the group | yes | yes | yes | yes | no |
| Q4 share outside the group | yes | yes | no | no | no |
| Q5 private online spaces | yes | yes | no | no | no |
| Q6 publish raw data | yes | no | no | no | no |
| Q7 publish derived volumes | yes | yes | no | no | no |
| Q8 publish derived numbers | yes | yes | no | yes | group statistics only |
| Q9 publish trained models | yes | yes | no | ask | ask |
| Q10 example images in papers | yes | yes | no | yes | no |
| Q11 anonymisation | none | none | per dataset | per dataset | per dataset |
| Q12 who agrees | no one | no one | the provider | the person | the provider |

- **Open access**: public data (OpenNeuro, data published with a paper under an open licence), and synthetic or simulated data.
- **Derived only**: the raw data may not be published, and everything else is free: a challenge dataset whose agreement stops redistribution of the files, or a study whose raw data waits for its paper. It may be shared with anyone and kept in private online spaces; anything derived may be published.
- **Group only**: data a provider or collaborator shared for the group's work, such as patient sets for method development or a site's test scans. Claude may view and analyse it, and the group may share it; nothing goes outside the group, into private online spaces or into a publication without that provider's permission for that dataset.
- **Ethics-approved patient data**: data collected under an ethics approval. Per-subject results with study codes and a few example images may be published with the paper. The approval and the access terms set the rest.
- **Restricted**: tightly governed data whose provider treats any leak seriously, often because of the scale of the project (a large biobank, say). Claude analyses it by script and doesn't view the images. It isn't shared in the group or outside it, and doesn't go in private online spaces. Raw and derived volumes, per-subject data, example images and personal information are not published; group statistics may be. Trained models and anything else follow the provider's terms. It is anonymised before anything leaves, and the provider must agree.

## In a README

The README of a folder that holds research data has one line: the preset, then any answers that differ, then Q11 and Q13 when known, separated by `;`. Usually that is the project README, and its line covers everything in the project.

```
permissions: open access
permissions: derived only; Q1 no, Q12 the person; Q11 IDs to study codes
permissions: group only; Q13 acknowledge the provider
permissions: restricted; Q9 yes if the access terms allow; Q11 IDs to study codes
permissions: ask (data agreement being checked)
```

`ask` in place of a preset means the preset isn't decided: the strictest answers hold. A work or data folder has its own line only when its data differs from the project's. A project or folder that holds no research data has no line. A `data/` folder always holds research data, so it always has a line, its own or its project's.

`check-layout.sh` reports permission problems as `no-permissions`, `unknown-permissions` and `open-to-group`; the `tidy-check` skill ([`templates/skills/tidy-check/`](../templates/skills/tidy-check/SKILL.md)) says what each means and how to fix it. A work or project folder with no line is not a finding by itself.
