#!/bin/sh
# Builds a small project from the files of a language, as its page says, and breaks each check once: one that does not
# stop is a failure. The exit code is the number of failed tests.
# usage: sh tests/languages.sh python|typescript|rust|cpp ...     cpp only on Linux: g++-16, CMake, Ninja
setup=$(cd "$(dirname "$0")/../skills/project-setup" && pwd) || exit 1
work=$(mktemp -d) || exit 1
trap 'cd /; rm -rf "$work"' EXIT
failed=0

try() {    # <name> <pass or stop> <text the output must have> <command...>
    name=$1 expected=$2 text=$3
    shift 3
    if out=$("$@" 2>&1); then got=pass; else got=stop; fi
    if [ "$got" = "$expected" ] && { [ -z "$text" ] || printf '%s' "$out" | grep -qF -- "$text"; }; then
        echo "ok      $name"
    else
        printf 'FAILED  %s: %s expected with "%s", %s\n%s\n' "$name" "$expected" "$text" "$got" "$out"
        failed=$((failed + 1))
    fi
}

python() {
    uv init --quiet --package --vcs none --author-from none --name demo . || return 1
    uv add --quiet --dev ruff ty pytest || return 1
    cp -R "$setup/files/common/." . && cat "$setup/files/python/pyproject.additions.toml" >> pyproject.toml || return 1
    mkdir tests
    printf '"""A demo."""\n\n\ndef half(value: float) -> float:\n    """Half of a number."""\n    return value / 2\n' \
        > src/demo/__init__.py
    printf '"""Shared."""\n\nimport pytest\n\n\n@pytest.fixture\ndef six() -> float:\n    return 6.0\n' \
        > tests/conftest.py
    good='"""Tests."""

import subprocess

from demo import half


def test_half(six):
    password = "made-up"
    assert half(six) == 3
    assert len(password) == 7
    subprocess.run(["git", "--version"], check=True)
'
    try_lint() { try "$1" "$2" "$3" uv run --locked ruff check --output-format concise; }
    printf '%s' "$good" > tests/test_half.py
    sed 's/^\[project.scripts\]$//; s/^demo = "demo:main"$//' pyproject.toml > new.toml && mv new.toml pyproject.toml
    uv lock --quiet || return 1
    try 'python: format' pass '' uv run --locked ruff format --check
    try_lint 'python: lint, with what is usual in a test' pass ''
    try 'python: types' pass '' uv run --locked ty check
    try 'python: test' pass '1 passed' uv run --locked pytest
    bad() {    # <name> <text> <file> <code>
        cp "$3" "$work/kept" && printf '\n\n%s\n' "$4" >> "$3"
        try_lint "python: $1" stop "$2"
        cp "$work/kept" "$3"
    }
    bad 'exec in a test' S102 tests/test_half.py 'def test_exec():
    exec("x = 1")'
    bad 'eval in a test' S307 tests/test_half.py 'def test_eval():
    assert eval("1 + 1") == 2'
    bad 'a shared helper without types' ANN001 tests/conftest.py 'def double(value) -> float:
    return 2 * value'
    bad 'assert in the package' S101 src/demo/__init__.py 'def check(value: float) -> None:
    """Demo."""
    assert value > 0'
    bad 'an except that hides errors' BLE001 src/demo/__init__.py 'def quiet() -> None:
    """Demo."""
    try:
        half(1)
    except Exception:
        return'
    printf '\n\ndef text() -> str:\n    """Demo."""\n    return half(1)\n' >> src/demo/__init__.py
    try 'python: a wrong type' stop 'invalid-explicit-return' uv run --locked ty check
}

typescript() {
    npm init -y >/dev/null || return 1
    npm pkg set type=module scripts.format='prettier --write .' scripts.format:check='prettier --check .' \
        scripts.types=tsc scripts.test='vitest run' \
        scripts.lint='oxlint --type-aware --deny-warnings --report-unused-disable-directives'
    npm install --save-dev --save-exact --no-fund --no-audit \
        typescript @types/node@26 oxlint oxlint-tsgolint prettier vitest >/dev/null || return 1
    cp -R "$setup/files/common/." . && cp -R "$setup/files/typescript/." . && mkdir src tests
    try 'typescript: the copied files have the format' pass '' npm run -s format:check
    printf 'export function half(value: number): number {\n  return value / 2;\n}\n' > src/half.ts
    printf 'import { expect, test } from "vitest";\n\nimport { half } from "../src/half.ts";\n\n%s\n' \
        'test("half of a number", () => {
  expect(half(6)).toBe(3);
});' > tests/half.test.ts
    npx prettier --write . >/dev/null
    for script in format:check types lint; do try "typescript: $script" pass '' npm run -s "$script"; done
    try 'typescript: test' pass '1 passed' npm test
    try 'typescript: no tests' stop 'No test files' npx vitest run nothing
    bad() {    # <name> <text> <script> <code>
        printf '%s\n' "$4" > "src/bad.${5:-ts}"
        try "typescript: $1" stop "$2" npm run -s "$3"
        rm "src/bad.${5:-ts}"
    }
    bad 'bad format' 'src/bad.ts' format:check 'export const a   =  1'
    bad 'wrong type' TS2322 types 'export const a: number = "x";'
    bad 'an index that may be outside' TS2322 types 'export const f = (a: readonly string[]): string => a[0];'
    bad 'an enum' TS1294 types 'export enum E { A }'
    bad 'JavaScript without types' TS7006 types 'export const f = (a) => a;' js
    bad 'any' no-explicit-any lint 'export const f = (a: any): number => a.b;'
    bad 'a forgotten await' no-floating-promises lint \
        'const g = async (): Promise<number> => 1; export const f = (): void => { g(); };'
    bad 'a value of any type handed on' no-unsafe-return lint \
        'export const f = (text: string): number => JSON.parse(text);'
    bad 'an empty text taken for a missing one' strict-boolean-expressions lint \
        'export const f = (a: string | undefined): number => (a ? 1 : 2);'
    bad 'a function without its type' explicit-module-boundary-types lint 'export const f = (a: number) => a + 1;'
    bad 'a missing case' switch-exhaustiveness-check lint \
        'export const f = (a: "x" | "y"): number => { switch (a) { case "x": return 1; } return 2; };'
    bad 'a suppression without a reason' ban-ts-comment lint '// @ts-expect-error
export const a: number = "x";'
    bad 'a suppression that is not needed' 'Unused oxlint-disable' lint \
        '// oxlint-disable-next-line typescript/no-explicit-any -- a reason
export const a = 1;'
}

rust() {
    cp -R "$setup/files/rust/." . && cargo init --quiet --lib --vcs none --name demo . || return 1
    cat Cargo.additions.toml >> Cargo.toml && rm Cargo.additions.toml
    good='//! A demo.

/// Half of a number.
#[must_use]
pub fn half(value: f64) -> f64 {
    value / 2.0
}
'
    tests='
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn half_of_a_number() {
        assert!((half(6.0) - 3.0).abs() < 1e-12);
    }
}'
    put() { printf '%s%s%s\n' "$good" "$1" "$tests" > src/lib.rs; }
    try_lints() { try "$1" "$2" "$3" cargo clippy --quiet --all-targets --all-features --locked -- -D warnings; }
    put '' && cargo generate-lockfile --quiet
    try 'rust: format' pass '' cargo fmt --check
    try_lints 'rust: lints' pass ''
    try 'rust: test' pass '1 passed' cargo test --locked
    bad() {    # <name> <text> <code>
        put "
$3
"
        try_lints "rust: $1" "${4:-stop}" "$2"
    }
    bad 'unwrap' unwrap_used '/// Demo.
#[must_use]
pub fn f(a: Option<u8>) -> u8 {
    a.unwrap()
}'
    bad 'a cast that loses digits' cast_possible_truncation '/// Demo.
#[must_use]
pub fn f(a: u64) -> u32 {
    a as u32
}'
    bad 'unsafe' 'unsafe' '/// Demo.
#[must_use]
pub fn f(a: &[u8]) -> u8 {
    unsafe { *a.get_unchecked(9) }
}'
    bad 'a suppression without a reason' allow_attributes_without_reason '/// Demo.
#[must_use]
#[expect(clippy::unwrap_used)]
pub fn f(a: Option<u8>) -> u8 {
    a.unwrap()
}'
    bad 'a suppression with one' '' '/// Demo.
///
/// # Panics
/// Without a value.
#[must_use]
#[expect(clippy::unwrap_used, reason = "a demo")]
pub fn f(a: Option<u8>) -> u8 {
    a.unwrap()
}' pass
    bad 'a suppression that is not needed' 'unfulfilled' '/// Demo.
#[must_use]
#[expect(clippy::unwrap_used, reason = "a demo")]
pub fn f(a: u8) -> u8 {
    a
}'
    put '' && sed 's/half_of_a_number() {/&\n        assert_eq!(std::hint::black_box(255_u8) + 1, 0);/' src/lib.rs > new.rs &&
        mv new.rs src/lib.rs
    try 'rust: an overflow in the release' stop 'attempt to add with overflow' cargo test --release --locked
    put '' && printf '\npub fn f( )->u8{1}\n' >> src/lib.rs
    try 'rust: bad format' stop 'Diff in' cargo fmt --check
}

cpp() {
    cp -R "$setup/files/common/." . && cp -R "$setup/files/cpp/." . || return 1
    cat > CMakeLists.txt << 'END'
cmake_minimum_required(VERSION 4.0)
project(demo CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
include(cmake/checks.cmake)
enable_testing()
add_executable(demo main.cpp)
add_test(NAME demo COMMAND demo)
END
    printf '#pragma once\n\nconstexpr int half(int value) {\n    return value / 2;\n}\n' > half.hpp
    good='#include "half.hpp"

int main() {
    const int three = half(6);
    return three == 3 ? 0 : 1;
}
'
    printf '%s' "$good" > main.cpp
    try_lint() { try "$1" "$2" "$3" uvx clang-tidy==23.1.8 --quiet -p build/linux-lint main.cpp; }
    try 'cpp: build and test' pass '100% tests passed' cmake --workflow --preset linux-release
    cmake --preset linux-lint > /dev/null || return 1
    try_lint 'cpp: lint' pass ''
    bad() {    # <name> <text> <file> <code before the main function>
        cp "$3" "$work/kept" && printf '%s\n' "$4" >> "$3"
        try_lint "cpp: $1" stop "$2"
        cp "$work/kept" "$3"
    }
    bad 'a variable that never changes' misc-const-correctness main.cpp 'int twice(int a) {
    int b = a + a;
    return b;
}'
    bad 'a use after the move' bugprone-use-after-move main.cpp '#include <string>
#include <utility>
std::size_t length(std::string a) {
    const std::string b = std::move(a);
    return a.size() + b.size();
}'
    bad 'a division by zero in a header' 'division by zero' half.hpp 'inline int bad(int a) {
    const int zero = 0;
    return a / zero;
}'
    bad 'a global variable' avoid-non-const-global-variables main.cpp 'int counter = 0;'
}

for language in "$@"; do
    mkdir "$work/$language" && cd "$work/$language" || exit 1
    case $language in
        python) python ;;
        typescript) typescript ;;
        rust) rust ;;
        cpp) cpp ;;
        *) echo "no test for $language"; exit 1 ;;
    esac || { echo "FAILED  $language: the project could not be made"; failed=$((failed + 1)); }
done
echo "$failed failed"
exit "$failed"
