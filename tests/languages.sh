#!/bin/sh
# Builds a small project from the files of a language, as its page says, and breaks each check once: one that does not
# stop is a failure. usage: sh tests/languages.sh typescript|rust ...     The exit code is the number of failed tests.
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

for language in "$@"; do
    mkdir "$work/$language" && cd "$work/$language" || exit 1
    case $language in
        typescript) typescript ;;
        rust) rust ;;
        *) echo "no test for $language"; exit 1 ;;
    esac || { echo "FAILED  $language: the project could not be made"; failed=$((failed + 1)); }
done
echo "$failed failed"
exit "$failed"
