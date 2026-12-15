# Permissions for new data

Go through this with the person before working with new data beyond scripts that strip personal information. Questions and presets: `docs/12-data-permissions.md`. Until it is answered, Claude sees no personal information and nothing is shared or published.

1. What is it, and where did it come from (public release, challenge, ethics approval, biobank, consortium)?
2. Which preset fits: `open access`, `derived only`, `ethics-approved patient data`, `consortium data`?
3. For each `ask` in that preset, the answer: Q2 see images and volumes, Q3 storage, Q4 share in the group, Q8 publish derived numbers, Q9 publish trained models, Q10 example images in papers.
4. Any answer that differs from the preset.
5. Q13: what anonymisation means for it (defacing, stripping headers, dates to ages, IDs to study codes).
6. Q15: any required acknowledgement or deletion date.

Write the answers as the README's line:

```
permissions: <preset>; <Qn answer that differs>; Q13 <...>; Q15 <...>
```
