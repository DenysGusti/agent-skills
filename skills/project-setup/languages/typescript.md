# TypeScript

Checked on 2026-12-25. Look the versions up again when this is older than about three months.

| Tool | Version | Where to look |
| - | - | - |
| Node.js | 26.15.1 (LTS) | nodejs.org |
| TypeScript | 7.1.2 | npmjs.com/package/typescript |
| oxlint, oxlint-tsgolint (lint with types) | 1.99.0, 7.1.2000 | npmjs.com/package/oxlint |
| prettier | 3.10.3 | npmjs.com/package/prettier |
| vitest | 5.1.2 | npmjs.com/package/vitest |
| playwright (only for a website) | 1.66.1 | npmjs.com/package/playwright |

A project that uses eslint, biome or another package manager without trouble keeps it.
**TypeScript, no JavaScript written by hand,** in every new project and for every new file: a wrong type is found before
the program runs, and Node.js runs `.ts` files as they are. The CI stops a `.js` file; one that a tool cannot read as
`.ts` is named there with its reason. JavaScript that is built (`dist/`) is not in git.

## A new project

```sh
npm init -y
npm pkg set type=module scripts.format="prettier --write ." scripts.format:check="prettier --check ." \
    scripts.types=tsc scripts.test="vitest run" \
    scripts.lint="oxlint --type-aware --deny-warnings --report-unused-disable-directives"
npm install --save-dev --save-exact typescript @types/node@26 oxlint oxlint-tsgolint prettier vitest
echo 26 > .node-version
```

Copy `files/typescript/`: `tsconfig.json`, `.oxlintrc.json`, `.prettierrc.json`, `.github/workflows/typescript.yml`.
In git: `package.json`, `package-lock.json`, `.node-version`. In `.gitignore`: `node_modules/`, `dist/`, `coverage/`.

`tsconfig.json` is for a program that Node.js runs. With a framework or a bundler start from the file it makes and take
over the strict options; `module` and `jsx` are its own.
Next.js: its eslint configuration needs TypeScript 6 (see the traps), so eslint stays there. `eslint.config.ts` needs
the package `jiti`; `postcss.config.ts` is read by Turbopack, not by webpack.

## Commands

```sh
npm ci                   # the packages, exactly as in package-lock.json
npm run format           # format:check: only look
npm run types
npm run lint             # -- --fix: read the diff afterwards
npm test
npm outdated             # newer versions: their own commit, with all checks
```

## An existing project

- JavaScript: propose the move to TypeScript, and start it when the owner has said yes; until then the step of the
  workflow that stops `.js` files is left out. The move: first `tsconfig.json` with `allowJs`, then file by file `git mv
  a.js a.ts`, the tests after each step, the files that others import most first. A type that is not known yet is
  `unknown`, not `any`.
- The strict options one at a time: `strict`, then `noUncheckedIndexedAccess` (it finds the most), then the others.
- `npx oxlint --type-aware --format=default` shows the findings with their rules: group them before fixing.

## Rules

- **Data from outside is checked when it comes in** (a schema library such as zod, or a function that looks): `as T` on
  parsed JSON is a claim that nobody checks.
- **No `@ts-expect-error` and no `oxlint-disable` in a new project:** `overrides` in `.oxlintrc.json` name the rule and the
  smallest path. Where a project has old ones: `// @ts-expect-error: reason`, never `@ts-ignore`, and
  `// oxlint-disable-next-line rule -- reason`; both report themselves when they are no longer needed.
- **The rules of oxlint:** four groups as a whole, of `restriction` and `style` only the rules that find mistakes. Tried on
  a website of 220 files (2026-12-28): all six groups gave 21,900 findings, most of them about style (numbers, short
  names, `async` itself); the chosen ones about 2,000, a quarter of them `!` behind a value that may be missing. An
  older project starts with `correctness` and `suspicious` (700) and adds a group when the one before is clean.
- **A promise is awaited or handled.** A forgotten one loses its error.

## A website

Only for a site that people outside use, and when its owner wants such a check: propose it, do not build it unasked. Types
and unit tests do not see a page that is broken in one browser or at one width. Tried with playwright 1.66 on a site of
about 500 pages.

- **Three engines, not many browsers:** Chromium, WebKit (Safari, in practice every browser on an iPhone), Firefox. One
  script opens the pages, one variable chooses the engine. `npx playwright install chromium webkit firefox` downloads
  several hundred MB into the home folder: ask first. In our run each engine named something the others did not: Firefox
  wrong MathML, WebKit a `ResizeObserver` loop, and only Chromium measures parts that move (`layout-shift`).
- **Widths:** a phone (360), a desktop, and the width where each wider layout starts, because there its columns have the
  least space.
- **What it reports:** errors of the page, a page that scrolls sideways, text that is cut off, parts that move while the
  page loads. Beside it two or three walks for the most used actions, which click like a user and load the page again.
- **Look at pictures too,** after a change that can be seen: one page of each kind that changed, at a phone and a desktop
  width, in the states that the change touches (empty, signed in, error). On a local copy with an invented account,
  pictures in a temporary folder. A test finds only what somebody thought of, not a large empty box. Repair what your
  change has caused; what was there before goes into the report.
- **What flickers is seen only frame by frame.** The end state and a check of `layout-shift` miss a text that is wrong for
  100 ms. In Chromium `Page.startScreencast` (`everyNthFrame: 1`) saves the pictures that were painted after loading
  again, on a slowed connection; look at the first ones. In a finished page the part that depends on the user (name, points) is the
  usual cause.
- **What waits for the server without need:** delay every answer by the same time (`page.route`, for example 400 ms) and
  write down when each request starts. Requests that start one after the other although they do not need each other are the
  reason why a page is slow only on a phone.
- **When:** Chromium before a release; in the CI only when it takes a few minutes, otherwise there one page of each kind.
  The other engines and widths after a change of the design, of a part that many pages use, or of the framework.
- **A finding that comes only sometimes** is opened again alone, up to three times. If it goes away, the report calls it
  unexplained, not passed.
- **The test is no visitor:** it blocks requests to other hosts (`page.route`), else it fills the owner's statistics.
- **Not seen by any of this:** a real finger, the keyboard of a phone over a field, a real Safari. The report says whether
  somebody has opened the site on a real phone.

## Traps

- **typescript-eslint does not run with TypeScript 7** (8.77 asks for a version below 6.1): hence oxlint. A tool that
  needs the old programming interface of the compiler gets version 6 beside it:
  `"typescript": "npm:@typescript/typescript6@..."` and `"@typescript/native": "npm:typescript@7..."`.
- **Node.js does not check types**, it leaves them out: a program that runs can still fail `npm run types`.
- **It leaves out only what is a type:** no `enum`, `namespace` or parameter properties; `erasableSyntaxOnly` finds
  them. Imports name the file with `.ts`.
- **`node --test` without any test is a pass**; `vitest run` fails.
- **`npm install` changes `package-lock.json`**, `npm ci` stops when it does not fit: the CI and the README use `ci`. An
  older npm (seen up to 11.9.0, not with 11.12.1) also removes the `libc` entries from it: an updated Node.js brings a
  newer npm.
- **`exactOptionalPropertyTypes`** can be at odds with the types of older libraries: then switch off this one, with the
  reason, not `strict`.
- **Prettier in a subfolder (e.g. `frontend/`):** Prettier reads `.gitignore` only in its own folder, not at the root of
  the repository. List build and cache folders (`.next/`, `out/`, `.cache/`) in `<subfolder>/.prettierignore`.
