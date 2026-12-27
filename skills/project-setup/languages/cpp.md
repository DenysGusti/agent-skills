# C++

Checked on 2026-12-25. Look the versions up again when this is older than about three months.

| Tool | Version | Where to look |
| - | - | - |
| CMake | 4.5.2 | github.com/Kitware/CMake/releases |
| Ninja | 1.13.2 | github.com/ninja-build/ninja/releases |
| GCC | 16.2 | gcc.gnu.org/releases.html |
| MSVC | 14.52 (cl 19.52), Visual Studio 2026 18.13 | learn.microsoft.com, Visual Studio release notes |
| clang-format | 23.1.8 | pypi.org/project/clang-format |

The CI may have older ones: Ubuntu 26.04 has g++ 15.2, its package `g++-16` is a snapshot from March 2026, before 16.1.

## Files

`files/cpp/`: `CMakePresets.json`, `cmake/checks.cmake` (warnings, sanitizers), `.clang-format`,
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
cmake --build --preset linux-release -- -k 0   # all warnings, not only those of the first file
```

Before warnings block: configure with `--compile-no-warning-as-error`.

## Rules

- **All warnings, as errors, for all targets.** What says nothing about the code is left out in `cmake/checks.cmake`, for
  the whole project, with its reason beside it. Code of others is no target of these options: `find_package`, or
  `FetchContent` or `add_subdirectory(... EXCLUDE_FROM_ALL SYSTEM)` before the `include`. Where they cannot come before
  it, make the warnings a function that is called for each own target; the sanitizer stays global and before them.
- **`NOLINT` and the like** name the check and the reason in the same line; the hook looks for it.
- **Each sanitizer has its own preset and build folder.** Address and thread cannot be in one program.
- **The number of jobs** is `CMAKE_BUILD_PARALLEL_LEVEL` in the environment, not in a preset.

## Traps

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
