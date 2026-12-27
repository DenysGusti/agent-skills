---
name: save-tokens
description: Works with fewer tokens and fewer minutes of a CI without checking less - fewer steps, short outputs, slow work in the background, helpers only where they pay off, results that are kept. Use it for long tasks with many steps, before starting several helpers, when a usage limit is near, or when asked why a session costs so much. Not a reason to leave out a test, a source or a question.
license: MIT
---

# Save tokens
**What costs:** every step sends the whole conversation again. So the price is about *number of steps × size of the
context*, and not the length of the answers. Measured in one long session of a web project (2026-12): 865 requests with
about 230,000 tokens each, 97 % of them read again from the cache; the answers were 0.5 %. A cached token is cheaper
than a new one, but not free.

What is never saved: a check, looking at the result, reading a source to the end, a question that only the owner can
answer. A mistake that is found late costs more than all of this saves. These rules change *how* a task is done, never
what is done or what you are allowed to do.

## 1. Fewer steps

- What does not depend on each other goes into one step: several files, several searches, several commands.
- A chain that is known in advance is one script (change, format, test, show the end), not five calls.
- **Never inside such a chain:** what cannot be undone (delete, publish, push). That is a step of its own, after a look
  at the result, and only when it is allowed.
- Several edits of the same kind: one script that replaces exact texts and says when a text is not there exactly once.
- Do not ask again what is already known: a file you have just written, a result from above. Exception: somebody else
  works in the same files.
- Do not look every minute whether something is ready. Start it in the background and be told, or wait in one command
  with an end condition and a time limit. In between go on with another
  part of the same task, when there is one.

## 2. Short outputs

An output stays in the context until the end and is paid for in every later step. In the session above a tenth of the
outputs held half of the text.

- Long output into a file, and only what matters on the screen: `command > $log 2>&1; echo "exit $?"; tail -5 $log`,
  with `$log` in the temporary folder and not in the repository. When it fails, search the file for the error.
- **Keep the exit code.** `command | tail` returns the code of `tail`, so a failed test looks green: `set -o pipefail`,
  or the form above.
- First search, then read only the lines around it. A large file is not read whole "to be sure"; a file that has to be
  understood is.
- Quiet forms: `git status --short`, `git log --oneline -5`, `git diff --stat` first, the `-q` of a test runner,
  `--json` with only the fields that are needed.
- A warning that comes at every command is reported once, with its cause.
- Pictures: one page of small ones instead of ten single ones, and only the part that has changed.

## 3. Helpers (subagents)

A helper keeps long outputs out of your context, but pays for its own, and begins with nothing.

- No more of them at a time than the owner allows; when nothing is said, one.
- Worth it: much to read and a short answer; work that runs beside yours; a check by somebody who has not seen your
  reasons. Not worth it: a few calls that you can do yourself.
- Give paths and not copied texts, the limits of the task, what is already known, and the form of the answer ("at most
  20 lines: place, mistake, proof").
- Do not do the same work again beside it. Check what it found, not everything it read.
- For a second round continue the same helper; it still knows the files. Exception: a check that must be unprejudiced.
- A simple task gets a smaller model, when the owner has allowed the choice.

## 4. Nothing twice

- Use the cache that a tool already has. One of your own is built only when the owner wants it: its key holds everything
  the result depends on, also the versions of the tools, it keeps only passes, and a run without it stays possible.
- While working, the check of the changed part; all checks once, at the end.
- **Minutes of a CI:** who may push does it once, when it is ready; a push into a running check starts it again. Who may
  update the main branch brings exactly the commit there that has passed.
- What was found out with effort goes into the place where the next one looks: the plan, the documentation, a test that
  is already there. No new file of notes for it.

## 5. The context

- The rule file (`AGENTS.md`) is in every request: only what holds for every task (Claude Code advises under
  200 lines). Work that comes now and then is a skill, which is loaded only when it is needed. Propose this; do not
  rewrite the rules of a project to save tokens.
- **Between two tasks the conversation is shortened** (`/compact`) or a new one is started; the owner decides which. An
  agent usually cannot start this itself. So it says so in one line when the moment is good: a piece of work is
  finished, nothing is running. Not in the middle of a task, and better before a long break than after it.
- Before that, what is done, decided and open is in the plan of the project. A new rule for `AGENTS.md` is proposed to
  the owner. Then any agent can go on, also another one. A memory that only one agent can read is not the place for it.
- **A limit of the account can stop the work at any place.** What was asked in the meantime has no answer then. When it goes
  on: look which requests are still open, name them, and check what the last command really did before it is run again.
- The cache holds only as long as the beginning stays the same and the break is short (Claude Code: five minutes or one
  hour). Another model in the middle of a task means that everything is read anew. Choose it at the start.
- Tools and servers that nobody uses are switched off by the owner. An existing program (`gh`, `psql`) needs no server.
- Short answers: the result, what was checked, what is open. No repetition of what stands in the file.

## 6. Measure

Do not guess where the tokens go. Look, change the largest item, and look again.

| | Shorten | Size of the context | Use of the account |
| - | - | - | - |
| Claude Code | `/compact` | `/context` | `/usage`, also the hit rate of the cache |
| Codex (CLI) | `/compact` | `/status` | `/usage` |
| Antigravity (CLI) | `/compact` | `/context` | `/usage` |

Claude Code also writes the numbers of each request into its logs in `~/.claude/projects/`, field `usage` (count each
message id once: it is written several times).

Sources, read on 2026-12-26: Claude Code on [costs](https://code.claude.com/docs/en/costs) and
[prompt caching](https://code.claude.com/docs/en/prompt-caching), the commands of
[Codex](https://learn.chatgpt.com/docs/developer-commands?surface=cli) and
[Antigravity](https://antigravity.google/docs/slash-commands). The numbers of the session are one measurement of the
author, with Claude Code. **Not verified:** how Codex and Antigravity charge for the cache and how long they keep it.
