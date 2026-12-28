# Rust

Checked on 2026-12-25. Look the versions up again when this is older than about three months.

| Tool | Version | Where to look |
| - | - | - |
| Rust (with cargo, clippy, rustfmt) | 1.101.0 | blog.rust-lang.org, `rustup check` |
| Edition | 2024 | what `cargo init` writes |

## A new project

```sh
cargo init --vcs none .          # --lib for a library
```

Append `files/rust/Cargo.additions.toml` to `Cargo.toml`; copy `rust-toolchain.toml`, `clippy.toml` and
`.github/workflows/rust.yml`. In git: `Cargo.lock`, also of a library. In `.gitignore`: `/target/`. The format is the one
of rustfmt without settings.

## Commands

```sh
cargo fmt --all                  # --check: only look
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --all-features --locked
cargo update                     # newer versions: its own commit, with all checks
```

Before warnings block: clippy without `-- -D warnings`.

## An existing project

- Format first. Then clippy with its usual rules, then `pedantic`: count the findings by rule; one that says nothing
  about this code gets `"allow"` in `Cargo.toml` with its reason.
- `unwrap_used` last: each place is a decision (hand the error on, handle it, or `expect` with why it cannot happen).

## Rules

- **No `#[allow]` and no `#[expect]` in a new project:** a rule is left out in `Cargo.toml`, with its reason. Where a project
  has old ones: `#[expect(rule, reason = "...")]`, which reports itself when it is no longer needed.
- **Warnings are errors on the command line, not in the source:** `#![deny(warnings)]` breaks the build of everyone who
  uses the crate when a new compiler has a new warning.
- **An error the caller can handle is a `Result`**; `panic!` is for a mistake in the program.
- **`unsafe`** is forbidden until something needs it. Then each block says in `// SAFETY:` why it is right, and the tests
  run under Miri (`cargo +nightly miri test`).

## Traps

- **A sum that is too large is wrong without a word in a release build:** hence `overflow-checks = true`; switch it off
  only where a measurement shows that it costs too much.
- **`as` cuts digits silently:** `try_from`, or `from` where nothing can be lost.
- **`cargo test` without any test is a pass:** read the number in the CI.
- **Without `rust-toolchain.toml`** every computer has its own compiler, and a new one brings new lints: the check turns
  red without a change. A new version is its own commit.
- **`--all-targets`**: without it clippy does not see the tests.
- **Levels of a group and of a single lint** in `Cargo.toml`: the group needs `priority = -1`, or cargo reports an error.
