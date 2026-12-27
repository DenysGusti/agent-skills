---
name: same-results
description: Proves that a program that calculates still gives the same results - after a refactoring, a speed-up, a port to another language, a merge of a long branch or an update of the compiler - or that a change alters only what it is meant to alter. Reference runs, a comparison that is shown to fail, the cases a change can reach, the search for the first difference. Use it when outputs are files or numbers that can be compared. Not for a user interface, and not for a small change that the unit tests already cover.
license: MIT
---

# Same results

"The outputs are equal" is worth as much as the cases that were run and the program that compared them. Most of the
rules here come from a rewrite of a large simulation, where the old and the new program had to agree byte for byte.

## How much

- A rename, a comment, a moved function: the build and the tests, nothing from here.
- A refactoring: a few quick cases while working, once at the end of a series and not after each step.
- Parallel code, numerics, a port, a merge of a long branch, all that is offered to others: every case it can reach.
- The project has a tool for this: use and repair that one, do not build a second beside it.
- A run of all cases that takes hours or fills the disk: say how long and how much, and ask first.

## 1. What "the same" means

Decide it before the first run, not after the first difference:

- **The same compiler, libraries and kind of machine:** the same bytes. Easy to check and leaves nothing to discuss.
- **Another compiler, system or language:** `exp`, `log`, `pow` differ in the last bits, so a limit is needed. Write
  down the limit and its reason; it is not raised to make a run pass. First see where the largest difference is.
- Times, paths and version numbers in the output are left out by name, and the list is short.

Run the unchanged program twice. Is it not equal to itself, look for the cause first: the order in which threads finish,
an unordered container that feeds a sum, random numbers without a fixed seed, memory that was never set.

## 2. The reference

- Made from a commit, not from changed files; the commit, the inputs and the settings are written beside it.
- Renewed only after a change that was meant to change results and has been proved, as a step of its own, named in the
  report. Never to get rid of a difference.
- After an update of the compiler: first the unchanged code against the old reference, so that its differences are not
  taken for those of the next change.

## 3. The comparison

It can be wrong too, and then everything looks fine. It must

- compare **all** files, say how many, and fail when there are none, fewer than expected, or a run has stopped;
- know the version of a file format: after a change of the format an old reader sees other values or crashes;
- name for the largest difference the file, the column, the place and both values;
- **not divide by almost nothing:** -2.95e-9 against -2.99e-9 looks like 1 %, but where the column goes to 1e5 it is
  zero after rounding. Relative to the larger value, but at least to a tiny part of the largest value of that column;
- **be seen to fail:** change one value of a copy by 0.1 %, leave out a row, leave out a file. Each must be reported.

## 4. The cases

- For each case: can the change act here? A path of the code that no case reaches is not checked, and equal outputs say
  nothing about it. When a change should alter something and nothing differs, add a case that it reaches.
- Quick cases are for work. Before the change is offered, all that it can reach, and the report names them: "equal in
  28 of 28 regions, 8 scenarios", or "only 3 of 28".
- **Equal to the old program is not correct:** both may have the same mistake. What must always hold (a balance, a sum
  of shares, a unit) is a test of its own, without the old program.

## 5. The run

- Commit first; run a copy of the program built from this commit, or a separate work tree. Then the work can go on, and
  it is clear what was checked. A failed build leaves the old program in place: check that the build ended well.
- Long runs: write down all variants that will be needed, also the options of an open decision and the combinations, and
  run them in one queue that notes what is done and can go on after a stop. Within the limits of the computer.
- Keep the outputs until the change is merged. The next question is often about another number of the same run. Then
  remove your own.

## 6. A difference

- Look for the **first** one: the earliest step in time, the first place, the first quantity in the order in which they
  are calculated. The largest one is often far behind the cause.
- Many commits: bisect. Two programs: print the same quantity from both at that place and step, and go back until it is
  equal.
- Repair it where it is created, not in a later reader, and take out what was added for the search.
- Usual causes: another order of a sum, a faster floating-point mode (`-ffast-math`), a multiplication and an addition
  joined into one, a value read before it is written, another rounding, `float` against `double`.
- It may be the old program that is wrong. Then the owner decides: keep the behaviour, or correct both.

## 7. A change that is meant to change results

- Say beforehand which files, quantities and cases may differ. Everything else stays equal; one that differs without
  having been named is explained first.
- Two programs that must agree get the same change, and are compared with each other afterwards.
- Show the effect in the few numbers that matter for the decision, for all cases, each option measured in the same way.

## 8. A merge

- **A long branch:** every line that it added is looked for in the result; one that is missing has a reason. Then three
  runs: the main branch, the branch, the result. Where the result differs from the branch, name the change of the main
  branch that makes the difference.
- **Several open changes** that may go in in any order: also check them together, not only each alone.
- What was checked is the commit that is offered, with the main branch of today. One of them has moved: check again what
  this can reach, and measure the numbers in the text again.
- After the merge compare with the real main branch once more. A change may have been taken back in the meantime.

## 9. Report

What was compared with what (commits), how many files and which cases, what "the same" meant, the largest difference and
its cause, that the comparison was seen to fail, and what was **not** run.
