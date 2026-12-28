---
name: project-setup
description: Sets up a new or an existing repository so that its rules are checked by programs and not by memory - git, rules for coding agents (AGENTS.md), git hooks, format, warnings as errors, type checker, tests, sanitizers, CI. For C++, Python, TypeScript and Rust. Use it to start a project, to add checks, a formatter, hooks or a CI to one, or to look over its setup. Not for a single script or for a change of the code itself.
license: MIT
compatibility: Needs git and a POSIX shell (on Windows the one of Git for Windows); network access to look up versions.
---

# Project setup

The aim: a rule that a program can check is checked by a program, on every computer, for every author; the rest is a
short text that everyone reads. Paths below are relative to the folder of this skill.

- `languages/`: `cpp.md`, `python.md`, `typescript.md`, `rust.md`: tools, commands, traps. Read the page of the language
  before step 5.
- `files/common/` and a folder per language: files to copy. Read a file before copying it; adapt it, do not add a
  second mechanism beside one the project has.
- `scripts/only_format.sh`: proves that a commit changed only the format.

Another language: say that there is no page for it and do steps 1 to 4 and 6; propose tools, do not guess commands.

## How much

As much as the project needs, not everything that is written here.

- **The order of the owner sets the limit.** Asked for a formatter: the formatter, its check and the report, nothing
  else. Asked only to look: change nothing. What else you notice goes into the report as a proposal.
- **A small project** (one person, a few files, no release): git, `AGENTS.md` with the commands, format, one linter or
  the warnings, the tests that exist. Hooks, a CI, sanitizers and frozen findings are proposed, not built.
- **An existing project keeps** its language, the oldest version it supports, its package manager, its libraries and
  their versions. Changing one of them is a task of its own that the owner gives.
- **Outside of the repository nothing is changed without a yes:** no program installed or updated (`uv` and `rustup`
  also download one by themselves), no global setting, no file in the home folder or in a folder above. Only temporary
  folders are free, and they are removed afterwards.

## Stop and ask

- before anything is deleted or overwritten that you did not make, also when git still has it;
- before the first commit in a project that has a history: may you commit, and on which branch;
- before the first commit, when the folder holds private or large files (step 1);
- before anything is published or pushed, a remote or a repository is created, the history is rewritten;
- which licence: never choose one for the owner;
- when the project has another tool for the same job (hooks, formatter, build): keep it or replace it?
- when a check finds more than a small series of commits can fix: show the counts, propose an order;
- when a rule here does not fit the project: say which and why. An answer is better than a workaround.

## 1. Look, change nothing

- `git status`, `git log --oneline -20`, the branches and remotes, the files with their sizes, README, build files, CI,
  hooks (`git config --get core.hooksPath`, `.git/hooks`), rule files of agents, how the tests run and whether they pass
  now.
- No git yet: list what must not go into it: keys and passwords, personal data, data and results, files over 1 MB,
  build folders. Any private or large file: ask first.
- Report what is there, what is missing, what would change. **When files are already there, this report comes first,
  and the work starts after the answer.**

## 2. Git

- No repository: `git init -b main`, `.gitignore` (the language page has its lines; private and large files by name),
  `git add -A`, **read `git status` before the commit**, then the first commit.
- `files/common/.gitattributes` and `.editorconfig`. In an existing project the line ends change:
  `git add --renormalize .` as its own commit.
- **Files that another program reads byte for byte** (exports of a vendor program, test data with fixed line ends): list
  their folders first and give them `-text` in `.gitattributes` and `unset` values in `.editorconfig`, before the
  renormalizing.
- On Windows git may then say "LF will be replaced by CRLF" for many files: harmless, the repository holds LF.

## 3. The rules

- `files/common/AGENTS.template.md` becomes `AGENTS.md`; fill every `<...>` and delete what does not apply.
  (The template has another name so that no agent takes it for rules.)
- No `CLAUDE.md`: Claude Code reads `AGENTS.md` itself since 2.1.277. But one `CLAUDE.md` or `CLAUDE.local.md` in the
  folder **or above it** and it reads only that one. In the repository: delete one that holds just `@AGENTS.md`. In a
  folder above, or with an older Claude Code: tell the owner. The place for personal
  notes is `~/.claude/CLAUDE.md`; the owner writes them.
- Nothing for one agent only. A skill of the project is written once, in `.agents/skills/<name>/SKILL.md`: Codex and
  Antigravity list it themselves, Claude Code does not look there but opens the file when `AGENTS.md` names the skill
  and says when to read it. So no `.claude/skills` with copies, links or pointers.
- Rules that exist in several files (`CLAUDE.md`, `GEMINI.md`, `.cursorrules`) are merged into `AGENTS.md`;
  contradictions are shown to the owner.
- A stricter rule of the project stays (for example: no suppression at all).
- Few rules, each with its reason. What a check enforces is not repeated as a rule. A ban needs a harm that has happened
  or is likely.

## 4. Hooks and the change check

- Copy from `files/common/`: `.githooks/`, `.github/workflows/changes.yml` (a plain `ls` hides both) and
  `tools/check_changes.sh`. Hook and CI run the same script: a computer without hooks changes nothing about what is
  accepted.
- `git config core.hooksPath .githooks` (once per clone: write it into the README), then `git add .githooks` and
  `git update-index --chmod=+x .githooks/*`, else Linux and macOS skip the hooks.
- With `core.hooksPath` set, git no longer runs what is in `.git/hooks`: Git LFS and other tools put their hooks there.
  Look first, and call them from the new hooks. **With husky or another manager of hooks** do not set it, the next
  `npm install` sets it back: call `sh tools/check_changes.sh` from its hook.
- The script stops every commit while a `CLAUDE.md` or another rule file for one agent is in git. When the owner keeps
  such a file, this check goes out of the script.
- `sh tools/check_changes.sh --all` shows what the whole project has; the CI runs it on the main branch, so old findings
  are fixed (or marked with their reason) before the workflow goes in. It reads what is staged: `git add .gitattributes`
  before `allow-large` counts. For keys in the old history: a scanner such as
  gitleaks, always before a private repository becomes public. A key that was pushed is replaced.

- A private project with words that must not get in (customers, addresses of servers): one pattern per line in the file
  `private-words.txt`. The hook reads it, names the file that has one, and stops the list itself from being committed.

## 5. The language
In a new project everything that was agreed at once. In an existing one, of what was agreed, in this order, each a
commit of its own that builds and passes the tests:

1. **The format.** Open branches will conflict: ask when is a good time. Run the formatter twice: the second run must
   change nothing. Commit it alone. For C++ and Python `sh scripts/only_format.sh HEAD` (with the path of the skill)
   must say that only the format changed; formatters of other languages also change quotes and commas, there read the
   diff and run the tests. Its full hash goes into `.git-blame-ignore-revs` in the next commit, so that `git blame`
   still names who wrote a line (GitHub reads the file; locally `git config blame.ignoreRevsFile
   .git-blame-ignore-revs`, and `git blame` then fails on a branch without the file). A squash or a rebase gives the
   commit another hash: enter the one that is on the main branch.
2. **The warnings.** All rules on; group the findings by rule with counts and read examples of each. Rules that find
   real bugs in few places: fix now, one rule per commit, a bug with its test. **A new project has no suppression in its
   source files** (`suppressions=none` in `tools/check_changes.sh`): the code is corrected or the rule is left out in
   the configuration, with its reason. A setting of the rule often fits better than leaving it out. Where the check is
   wrong, the exception is as small as it can be:
   - a few places in a project that already has suppressions (`suppressions=reason`): one with its reason in that line;
   - places in one kind of file: single rules, not groups, for the smallest path that fits (tests, but not the
     helpers they share);
   - the whole project: only a rule that finds no mistakes (a style the owner decided against, a note about padding or
     inlining). One that can find a mistake is not switched off everywhere because it is wrong in ten places.
3. **Blocking as soon as possible,** so that no new mistake gets in while the old ones are being fixed. Few findings:
   fix them all first. Many: freeze the places, not the rules, in one commit, each with a marker such as `baseline
   2026-12`, which nobody takes for a checked exception. Then warnings are errors, in the hook or the CI. A tool that
   cannot freeze places: the rule only reports in the files that have old findings and blocks in all others.
4. **The frozen places go away,** one rule per commit, likely bugs first, style last; their number only falls. A place
   that turns out to be right gets its real reason instead of the marker. When none is left: `suppressions=none`.

**The scripts and workflows too:** `uvx --from shellcheck-py==0.12.0.1 shellcheck` over the shell scripts and hooks,
`uvx --from actionlint-py==1.7.12.25 actionlint` over the workflows (it may not know the newest runners yet: `-ignore`
with that one message). They find what is otherwise seen only in a run of the CI.

**After the linter is in,** the rules it checks leave `AGENTS.md`; what no program can judge stays there. Code is not made
worse to please a rule: then the rule is left out for the whole project, with its reason in the configuration.

Old exceptions that many files share usually have one cause: a small typed helper for it takes them all away, better than the
same change in each file. When tests are rewritten for this, compare before and after how many comparisons (`assert`,
`expect`) each file has and read those that changed: a test that became weaker stays green.

**Versions of the tools you add are looked up, not remembered,** at the place of the release (the project's own releases
page, PyPI, npm): the newest stable one, no preview. The language pages have a date; when it is older than about three
months, look up again. An action of the CI is pinned to the commit of its newest release: `gh api
repos/<owner>/<action>/commits/<tag> --jq .sha`, with the version as a comment behind it.

**Limits and local paths of this computer** (threads, local folders, OS quirks) go into its environment
or `CMakeUserPresets.json`, never into a file in git.

**Two or more stacks in one repository** (e.g. `frontend/` and `backend/`): add one small runner at the root (such as
`tools/dev.py check` / `format`) that runs every stack in order, so agents do not guess working directories or
environment variables.

**A deploy, only when the owner has ordered work on it;** otherwise propose it in the report. Not where the host already goes
back by itself. The version that ran last stays on the server, stopped or running, until the new one has answered a request
that only reads (with a database: one that needs it). Without an answer the old one starts again. Only the program goes
back, never the data: no migration is undone and no backup is loaded without a yes. So a change of the database only adds;
one that cannot is asked about first. Afterwards one older version is kept, and only older ones of this project are
removed. A pause of some seconds is fine for a small site: no second server and no cluster without a yes.

## 6. Prove it
A check that has never failed is not known to work. Make each one **that you added or changed** fail once, see that it
stops, undo; in a copy (`git worktree` in a temporary folder), not in the files of the owner. From the list below only
what this project has. When a planted mistake is missed, look at the plant first: it may change nothing that is checked.
A rule with a number: the check uses the same number, not one near it.

- a file over the limit, a file named `.env`, a suppression (or one without a reason): the commit is stopped;
- a badly formatted line, a warning, a wrong type, a failing test: each its own check fails;
- **the tests themselves,** when tests are part of the order: three to five small mistakes in the most important code,
  one at a time (a part of a sum left out, a factor 0.99, a record not written), and undone at once: a mistake that no
  test finds shows what is not tested;
- **the time of each check:** people and agents skip one that takes minutes. Measure. Only one that disturbs the daily
  work (more than about a minute before a commit) is made faster, without testing less: parallel, with the cache its
  tool has (ccache, the build system), slow parts only in the CI or before a push. A cache of your own needs a yes: it
  keeps only passes, its key holds everything the result depends on, also the versions of the compiler and the
  interpreter, and afterwards the same planted mistakes must fail;
- C++: a read past the end of an array in a test: the sanitizer build fails;
- a deploy: a version that does not start, on a copy with invented data: the old one answers again;
- a clean clone in another folder: the commands of the README work as written there; a file that is not in git but
  needed is named in the README, and the program says so when it is missing;
- tests that need such a file cannot run in the CI: they are skipped there with that reason, and `AGENTS.md` names them
  under "nobody but the author", to run before a push;
- the CI, once the owner agreed to push: open the run and read it, also that the tests really ran (their number).
**Equal outputs prove only what the cases reach.** When a change is meant to change results and the comparison with the
old ones shows no difference, the cases do not reach it: add one that does, before calling the change correct.

## 7. Report
What was changed (commits), what each check showed when it was made to fail, what was **not** checked, what the owner
has to decide. Versions with the date and the place of the lookup.
