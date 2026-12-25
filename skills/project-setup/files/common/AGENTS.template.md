# <PROJECT>: instructions for coding agents

<ONE OR TWO SENTENCES: WHAT IT IS, FOR WHOM, WHAT MATTERS MOST>

This file is the only place of the rules, for every agent. No second rule file beside it: two copies drift apart, and
with a `CLAUDE.md` or `CLAUDE.local.md` Claude Code no longer reads this one.

## Commands

- Build: `<COMMAND>`
- Tests: `<COMMAND>`
- Format, lint, types: `<COMMAND>`
- All checks, as the CI runs them: `<COMMAND>`
- Once per clone: `git config core.hooksPath .githooks`

## Skills

Open the file before a task it is for and follow it, also if your program does not list the skills; do not answer or
start from the name alone.

- `<NAME>` (`.agents/skills/<NAME>/SKILL.md`): <WHEN>

## Rules

- **Done means the result was looked at:** the output opened, the number compared, the page seen. A command that ended
  without an error is not a result. What was not checked is named in the report.
- **A finding of a check is fixed at its cause**, found with a small example first; code is not rewritten until the
  message goes away.
- **A suppression** (`NOLINT`, `type: ignore`, `noqa`) names its rule and its reason in the same line, and only where the
  check is wrong about this line. In the configuration a single rule is switched off for the smallest path that fits,
  with its reason; for the whole project only one that finds no mistakes.
- **A check that looks wrong is reported, not passed by:** stop, say which one, why, and what you propose. No
  `--no-verify`, no skipped or loosened test, no `|| true`: a green check reached that way hides the next real error. "Not
  done, because" is a good result.
- **A change of a check** (hook, CI, format, warnings, an expected value) is its own commit and is named in the report.
- **Problems are visible:** bad input stops with the file and the place; no default value that hides it.
- **Versions are looked up, not remembered:** the newest stable one, pinned in a file in git.
- **What one computer has is not a rule:** thread limits, paths and keys are in its environment or in files outside git.
- Tests come with the behaviour they test; an expected value comes from the requirement, not from the program's output.
- **What must always hold is a test:** a balance, a sum of shares, a unit, an order. A comparison with an older result
  cannot see an error that both have. Inputs drawn at random with a fixed seed show more than one worked example.
- One topic per commit; its text says why. Documentation changes in the commit of the code it describes.
- <WHAT IS SPECIAL HERE: ONLY WHAT AN AGENT CANNOT SEE IN THE CODE>

## Who checks what

- the compiler / linter / type checker: <WHAT>
- the git hooks (`.githooks/`): private and too large files, keys, conflict markers, suppressions without a reason
  (`tools/check_changes.sh`); the co-author line of an agent; the main branch only moves forward
- the CI (`.github/workflows/`): the same script, and <BUILDS AND TESTS>
- nobody but the author: every other line of this file. Read your own diff against it before a commit.
