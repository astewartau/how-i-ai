# Permissions for new data

Go through this with the person before working with new data beyond scripts that strip personal information. Questions and presets: `docs/12-data-permissions.md`. Until it is answered, Claude sees no personal information and views no images, and nothing is shared or published.

1. What is it, and where did it come from (public release, challenge, a collaborator or provider, ethics approval, biobank, the person's own records)?
2. Which preset fits: `open access`, `derived only`, `group only`, `ethics-approved patient data`, `private`?
3. For each `ask` in that preset, the answer (`ethics-approved patient data`: Q9 publish trained models).
4. Any answer that differs from the preset, for example Q2 (may Claude view the images) or Q5 (private online spaces).
5. Q13: what anonymisation means for it (defacing, stripping headers, dates to ages, IDs to study codes).
6. Q15: any required acknowledgement or deletion date.

Write the answers as the README's line:

```
permissions: <preset>; <Qn answer that differs>; Q13 <...>; Q15 <...>
```
