# C++

Checked on 2026-12-28. Look the versions up again when this is older than about three months.

| Tool | Version | Where to look |
| - | - | - |
| CMake | 4.5.2 | github.com/Kitware/CMake/releases |
| Ninja | 1.13.2 | github.com/ninja-build/ninja/releases |
| GCC | 16.2 | gcc.gnu.org/releases.html |
| MSVC | 14.52 (cl 19.52), Visual Studio 2026 18.13 | learn.microsoft.com, Visual Studio release notes |
| clang-format, clang-tidy | 23.1.8 | pypi.org/project/clang-format, pypi.org/project/clang-tidy |

The CI may have older ones: Ubuntu 26.04 has g++ 15.2, its package `g++-16` is a snapshot from March 2026, before 16.1.

## Files

`files/cpp/`: `CMakePresets.json`, `cmake/checks.cmake` (warnings, sanitizers), `.clang-format`, `.clang-tidy`,
`.github/workflows/build.yml`. In `CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 4.0)
project(<name> CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
include(cmake/checks.cmake)      # after libraries that are built along, before the own targets
enable_testing()
# targets, add_test(...)
```

`.gitignore`: `/build/`, `/CMakeUserPresets.json`, `/.idea/`, `/.vs/`, `/.vscode/`, `/cmake-build-*/`.

## Commands

```sh
cmake --workflow --preset linux-release        # configure, build, test; windows-release in a developer prompt
cmake --workflow --preset linux-sanitize       # memory errors and undefined behaviour
cmake --workflow --preset linux-threads        # data races
git ls-files -z '*.cpp' '*.hpp' '*.h' '*.ixx' | xargs -0 uvx clang-format==23.1.8 -i
# the linter: a configuration without the options that only g++ knows
cmake --preset linux-lint
git ls-files -z '*.cpp' '*.cc' | xargs -0 uvx clang-tidy==23.1.8 --quiet -p build/linux-lint
cmake --build --preset linux-release -- -k 0   # all warnings, not only those of the first file
```

Before warnings block: configure with `--compile-no-warning-as-error`.

## Rules

- **All warnings, as errors, for all targets.** What says nothing about the code is left out in `cmake/checks.cmake`, for
  the whole project, with its reason beside it. Code of others is no target of these options: `find_package`, or
  `FetchContent` or `add_subdirectory(... EXCLUDE_FROM_ALL SYSTEM)` before the `include`. Where they cannot come before
  it, make the warnings a function that is called for each own target; the sanitizer stays global and before them.
- **The linter:** clang-tidy sees what no warning does (a variable that could be `const`, a use after the move, a copy
  that is not needed). First `WarningsAsErrors: ''` and count the findings by rule. A rule is corrected everywhere, or
  left out in `.clang-tidy` for the whole project with its reason. Good reasons: it cannot be followed (no includes with
  `import std`), it contradicts another rule or a decision of the project, it only guesses (names, two numbers side by
  side). Many rules have an option that fits better than leaving them out. Not a reason: many findings.
- **Correct the code for a rule only when it gets better or stays as good.** An algorithm that says what it does
  (`ranges::find`) is not rewritten as a loop to please a rule, and a clear loop not as a view with a lambda.
- **Measure the speed after the rules too,** not only the results: four short sums over `ranges::fold_left` and a member
  pointer instead of loops cost 5 to 7 % of the running time with MSVC. In code that runs millions of times: a loop.
- **What the linter checks goes out of `AGENTS.md`** (`const`, global variables, casts), once a planted mistake has
  stopped it. It cannot check masks around a wrong value, the order of a sum, or who owns what: those stay as text.
- **No `NOLINT` and no `#pragma` against a warning** in a new project; the hook stops them. A program of 90 modules got
  along without one: 18 rules are left out in its `.clang-tidy`, each with its reason. In a project that has old ones
  they name the check and the reason in the same line.
- **Each sanitizer has its own preset and build folder.** Address and thread cannot be in one program.
- **The number of jobs** is `CMAKE_BUILD_PARALLEL_LEVEL` in the environment, not in a preset.

## Traps

- **clang-tidy on modules** needs module files made by the clang of the same version, not by g++ or MSVC: a build folder
  of its own with that clang and `CXX_CLANG_TIDY` as a property of the own targets; CMake then checks each file
  when it is built, and later only what has changed. Version 21 crashed on a program with 90 modules, 23 did not. With
  `import std` of libstdc++ (up to 16.2) clang does not find the `|` of the views: a copy of its `std.cc`, for this
  build only, exports it.
- **clang-tidy is slow because of `clang-analyzer`,** which follows every call into the standard library: 18 s instead of
  2.5 for one file, and its limit of steps is used up there. The two options in `ExtraArgs` of `.clang-tidy` made it 4 to
  7 times faster, and it found 9 of 12 planted mistakes instead of 8. They must go through `-Xclang -analyzer-config`; as
  `CheckOptions` they are ignored without a message. While working: only the changed files.
- **`CXX_CLANG_TIDY` hides findings at the start:** one in a central module stops all files that import it. For the first
  list build the modules without the linter, then run it over all files at the same time.
- **`clang-tidy --fix`** changes headers from several files at the same time: one file after the other, then build,
  format, read the diff and run the tests.
- **A rule can be wrong itself,** or two can contradict each other: in clang-tidy 23 `readability-suspicious-call-argument`
  counts the arguments of a `[]` with several indices one too far. Look at three findings before correcting a hundred.
- **`modernize-use-designated-initializers`** makes a constant of ten numbers readable and a list of 200 tests worse (every
  body moves to the right): give the struct of such a list or table a constructor.
- **A tool that reads the sources with a pattern** (a table of settings, a list of names) finds nothing after such a change
  and goes on with an empty list. All unit tests were green; only a run of the whole program showed it. Such a tool stops
  when it reads nothing or fewer entries than there are.
- **Three compilers find different things.** After clang was clean, MSVC stopped at a signed size and at a `thread_local`
  in an `inline` function of a module (it does not link), g++ at `ranges::stable_partition` (a false null pointer in its
  own library; `ranges::stable_sort` with a key does the same job).
- **Undefined behaviour is only printed** by default: the program goes on, ends with 0, and the test passes. Hence
  `-fno-sanitize-recover=all`.
- **No tests is a pass** for `ctest`, unless the preset says `"noTestsAction": "error"`.
- **CTest sees one test program as one test**, so nothing in it runs in parallel. When it takes long, let it run a part
  of its tests by an argument, register the parts, and give the number of jobs in the environment (`CTEST_PARALLEL_LEVEL`).
- **A template of others that comes in through a module** is reported in our file by MSVC, also with `/external`: leave
  out that one warning for our targets, with the reason beside it (seen with C4201).
- **Warnings together with a sanitizer** give false reports in g++ (GCC manual, Instrumentation Options): there they do
  not stop the build. The same sources are built without one.
- **MSVC has only the address sanitizer**, and it does not work with `/RTC1` of a CMake Debug build: the preset uses
  `RelWithDebInfo`.
- **The same bytes only with the same compiler:** `exp`, `log` and `pow` come from its library and differ in the last
  bits, also after an update. For programs that calculate see the skill `same-results`.
- **Random test inputs:** the engines of `<random>` give the same numbers with every compiler, the distributions do not.
  For the same cases everywhere, scale the bits of `mt19937_64` yourself.
- **`assert` is empty in Release and RelWithDebInfo** (`NDEBUG`): tests need a check of their own.
- **`InsertBraces` of clang-format changes more than whitespace.** Switch it on in a second commit and prove that one with
  `only_format.sh HEAD '{}'`.
- **Sorted includes** can break old code that depends on their order: `SortIncludes: Never` in the format commit.
- **Versions of clang-format differ** in what they write; the one in the CI decides.
- **Ninja on Windows** needs the environment of the compiler: a developer prompt, or `vcvars64.bat` as in `build.yml`.
- **A green test of an old program:** a failed build leaves the previous one in place. `cmake --workflow` stops there.
