# Python

Checked on 2026-12-25. Look the versions up again when this is older than about three months.

| Tool | Version | Where to look |
| - | - | - |
| Python | 3.15.3 | python.org/downloads |
| uv | 0.14.0 | github.com/astral-sh/uv/releases |
| ruff | 0.17.8 | pypi.org/project/ruff |
| ty (types) | 1.5.0 | pypi.org/project/ty |
| pytest | 9.2.0 | pypi.org/project/pytest |

A project that already uses mypy or pyright without trouble keeps it. mypy is also the choice when a library needs one
of its plugins.

## A new project

```sh
uv init --package --vcs none --author-from none --python 3.15 .
uv add --dev ruff ty pytest
```

Append `files/python/pyproject.additions.toml` to `pyproject.toml`, copy `files/python/.github/workflows/python.yml`.
In git: `pyproject.toml`, `uv.lock`, `.python-version`. In `.gitignore`: `.venv/`, `__pycache__/`, `dist/`, `build/`,
`*.egg-info/`, `.pytest_cache/`, `.ruff_cache/`.

An older uv than in the table: tell the owner, an update changes it for all projects of the computer.

When `requires-python` allows older versions, the CI tests the oldest and the newest: a second axis `python` in the
matrix, given to uv as `UV_PYTHON`.

When a needed library has no wheel for the newest Python yet, take the one before it and say so.

## Commands

```sh
uv sync --locked                  # the environment, exactly as in uv.lock
uv run --locked ruff format       # --check: only look
uv run --locked ruff check        # --fix: read the diff afterwards
uv run --locked ty check
uv run --locked pytest
uv lock --upgrade                 # newer versions: its own commit, with all checks
```

## An existing project

- A project with pip or poetry keeps it: the versions of ruff and pytest go where its other tools stand, and the
  commands of this page run without `uv run`. Only when the owner wants uv: `uv init --bare`, then `uv add -r
  requirements.txt`; compare the versions in `uv.lock` with those that are installed where it works today, before the
  old file goes.
- Format first, then the rules of ruff: `uv run ruff check --statistics` gives the counts. Start with `E`, `F`, `B`,
  then add groups.
- Old `noqa`: `RUF100` first, it finds those that suppress nothing. Only the rest need a reason.
- Scripts that run only inside of another program (Blender, QGIS) are no uv project: a `ruff.toml` and `uvx ruff check`
  in the CI, and say in the report that their tests and types are not checked.
- Freeze old findings: `uv run ruff check --add-noqa="baseline 2026-12"` writes the rule and the marker behind each
  line; `RUF100` reports the ones that are no longer needed, `grep -rc` counts the rest. `ty check --add-ignore` does
  the same for types but writes no reason: add the marker, else the hook stops the commit.
- Exceptions for single rules, not for a group: all of `S` in the tests also hides `exec` and `eval` (S102, S307), and
  `ANN` for the whole folder leaves `conftest.py` and shared helpers without types.
- Foreign letters in texts (RUF001 to RUF003): the few that are meant go into `allowed-confusables`; the rule stays on
  and finds a Cyrillic letter in a name.
- Types last: `ANN` and `ty` from the modules that others use most. In scripts without types ty finds little.
- **Read every line that `--fix` changes in a test.** It can leave a test that is always true: `{2, 2, 5} == {2, 5}`
  becomes `{2, 5} == {2, 5}` (B033), two nested `max` become the same call on both sides (PLW3301), and
  `lambda: run().stdout.strip()` becomes `run().stdout.strip`, which runs once at the definition (PLW0108).
- `zip` without `strict` (B905): ruff writes `strict=False`, which only hides the question. `strict=True`, and
  `itertools.pairwise` for neighbours.

## Rules

- **In a uv project run everything with `uv run`**, never the Python that happens to be on the path; no `pip install`
  into the environment: it would not be in `uv.lock`.
- **No `noqa` and no `type: ignore` in a new project:** `per-file-ignores` of ruff and `[[tool.ty.overrides]]` name the
  rule and the smallest path. Where a project has old ones:
  **`# ty: ignore[rule]  reason`** and **`# noqa: RULE  reason`**, with the rule and, in the same line, the reason. ruff
  asks for the rule (`PGH`), ruff and ty report one that is no longer needed, the hook looks for the reason.
- **`except Exception: pass` is no handling:** a caught error is one the code knows what to do with.
- **Notebooks** are for looking at results; code that is used twice goes into the package and gets a test. Clear the
  outputs before a commit when they hold private data.

## Traps

- **`uv init` writes your name and e-mail** from the git settings into `pyproject.toml`: `--author-from none`.
- **`uv init` takes a Python that is already installed**, not the newest one: give `--python`.
- **`uv run` without `--locked` updates `uv.lock` silently** when it does not fit `pyproject.toml`; the CI uses
  `--locked` and stops there.
- **A function without types is not checked** in what it returns to others: hence the rules `ANN`.
- **`python -O` removes `assert`:** in the package raise an exception; `assert` is for tests.
- **ruff format changes more than whitespace** (quotes, commas, brackets): `only_format.sh` compares the syntax trees.
- **Tests that import from the folder** and not from the installed package miss packaging errors: the `src/` layout of
  `uv init --package` avoids it.
- **Nested `uv run` across two Python projects** (e.g. root and `backend/`): the outer `uv run` sets `VIRTUAL_ENV`, so
  the inner one warns that it does not match. Remove `VIRTUAL_ENV` from the child environment in a runner script.
