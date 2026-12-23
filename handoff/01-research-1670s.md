I want a short historical check for a game set in rural England in the 1670s. Please research it,
write it up, commit and push.

## Get the code
`master` in this repository is intentionally empty. Everything is on the branch
`claude/practical-pascal-udkcgt`:

```bash
git fetch origin claude/practical-pascal-udkcgt
```

```bash
git checkout -B claude/practical-pascal-udkcgt origin/claude/practical-pascal-udkcgt
```

Read `decisions/restoration.md` first. It is the design.

## What to find out
Use web search, and cite a source link for every claim.
1. Water mills: toll (the miller's share), who owned them, how the miller was paid, wheel types, what
   the wheel could drive (grindstone, bellows, hoist, fulling, sawing), how wheels were repaired.
2. Who was responsible for clearing streams and watercourses (manor courts, Commissions of Sewers,
   tenants) and what happened to people who blocked them.
3. A labourer's pay and a youth's pay per day; how a cottage could be granted or held.
4. Tools for this work (billhook, levers, long poles, hooks, ropes), pack-horse traffic, and the
   names in period use.
5. The farming year: sowing, haymaking and harvest months.
6. Dress for a labourer, miller, farmer, fisher, trader, steward and youths, in enough detail to
   model simple low-poly figures.
7. Plausible given names for the neighbours. The current names are placeholders.

## Deliverable
`docs/research/england-1670s.md`, under 300 lines. For each topic: what is well supported, what is
uncertain, and what it changes in the design. Start with a list of anything in the design that is
historically wrong. Do not edit the design or any code.

## Commit and push
You have my permission to push to `claude/practical-pascal-udkcgt`. No force-push, no pull request,
no other branch, and do not merge `master` into it. No AI attribution lines in commit messages.
Another session may push to the same branch, so run this before pushing:

```bash
git pull --no-rebase origin claude/practical-pascal-udkcgt
```

```bash
git push origin claude/practical-pascal-udkcgt
```

If the push is refused with a 403, retry once, then tell me. Finish by telling me the commit hash.
