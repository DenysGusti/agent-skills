#!/bin/sh
# Tests of the hooks and of only_format.sh in a repository of their own, in a temporary folder that is deleted at the
# end. usage: sh tests/hooks.sh        The exit code is the number of failed tests.
setup=$(cd "$(dirname "$0")/../skills/project-setup" && pwd) || exit 1
work=$(mktemp -d) || exit 1
trap 'cd /; rm -rf "$work"' EXIT
# nothing of the user's own git settings and of the agent that runs the tests
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.org
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.org
unset CLAUDECODE CODEX_THREAD_ID ANTIGRAVITY_AGENT CURSOR_AGENT AI_AGENT COPILOT_AGENT COPILOT_CLI
failed=0

result() {    # <name> <expected: pass or stop> <exit code> [<text the output must have>]
    if [ "$3" -eq 0 ]; then got=pass; else got=stop; fi
    if [ "$got" = "$2" ] && { [ -z "$4" ] || printf '%s' "$out" | grep -qF -- "$4"; }; then
        echo "ok      $1"
    else
        printf 'FAILED  %s: %s expected, %s\n%s\n' "$1" "$2" "$got" "$out"
        failed=$((failed + 1))
    fi
}
try() {    # <name> <pass or stop> <text> <command...>
    name=$1 expected=$2 text=$3
    shift 3
    out=$("$@" 2>&1)
    result "$name" "$expected" $? "$text"
}
undo() { git reset -q --hard && git clean -qfd; }

git init -q -b main "$work/repo" && cd "$work/repo" || exit 1
cp -R "$setup/files/common/." . && mv AGENTS.template.md AGENTS.md
git config core.hooksPath .githooks
git config core.safecrlf false     # no notes about line ends in between
git config core.fileMode false    # as on Windows: the bit is set only in git
chmod +x .githooks/*
git add -A && git update-index --chmod=-x .githooks/pre-push
try 'a hook without the executable bit' stop '.githooks/pre-push' git commit -qm first
git update-index --chmod=+x .githooks/pre-commit .githooks/commit-msg .githooks/pre-push
try 'a template that is not filled in' stop 'not filled in' git commit -qm first
sed 's/<[A-Z][A-Z]/filled/g' AGENTS.md > filled && mv filled AGENTS.md && git add -A
try 'the first commit' pass '' git commit -qm first

echo 'int main() { return 0; }' > 'a file.cpp' && git add -A
try 'a normal commit' pass '' git commit -qm normal

head -c 1500000 /dev/zero > big.bin && git add -A
try 'a too large file' stop 'big.bin: 1500 kB' git commit -qm big
printf '# the test needs it whole\nbig.bin allow-large\n' >> .gitattributes && git add -A
try 'a large file that is allowed' pass '' git commit -qm big

mkdir conf && echo 'A=1' > conf/.env && git add -A
try 'a secret-like file' stop 'conf/.env' git commit -qm env
undo && echo 'A=' > .env.example && git add -A
try 'its example' pass '' git commit -qm example

# put together here, so that this file is no finding itself
key="AKIA$(printf 'A%.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16)"
printf 'x\nkey = "%s"\n' "$key" > conf.ini && git add -A
try 'a key in a text' stop 'conf.ini:2' git commit -qm key
if printf '%s' "$out" | grep -q "$key"; then out='the key itself is printed'; result 'the key is not printed' pass 1; fi
printf -- '-----BEGIN %s KEY-----\n' 'RSA PRIVATE' > conf.ini && git add -A
try 'a private key' stop 'conf.ini:1' git commit -qm key
undo

printf 'secret-customer\r\n\r\n10\\.1\\.[0-9]+\r\n' > private-words.txt && printf 'a\nfor Secret-Customer\n' > w.txt
git add w.txt
try 'a private word' stop 'w.txt:2' git commit -qm word
if printf '%s' "$out" | grep -qi customer; then out='the word itself is printed'; result 'the word is not printed' pass 1; fi
printf 'a\nb\n' > w.txt && git add w.txt
try 'no private word' pass '' git commit -qm word
printf 'foo(bar\nsecret-customer\n' > private-words.txt && printf 'secret-customer\n' > w.txt && git add w.txt
try 'a list of private words with a wrong pattern' stop 'wrong pattern' git commit -qm word
printf 'a\nb\n' > w.txt && git add w.txt
git add -f private-words.txt
try 'the list of private words' stop 'private-words.txt' git commit -qm list
git reset -q && rm private-words.txt

# none: the script as it is copied
none() { printf '%s\n' "$2" > "$1" && git add -A && try "no suppression: $1" stop "$1:1" git commit -qm lint; undo; }
none b.cpp 'int x; // NOLINT(some-check): the library needs this name'
none c.cpp '#pragma GCC diagnostic ignored "-Wshadow" // the library needs this name'
none b.py 'x = 1  # noqa: E501  the address is one word'
none b.ts '// @ts-expect-error: the stub is wrong'
none b.rs '#[expect(clippy::unwrap_used, reason = "a demo")]'
# reason: a project that has old ones
sed 's/^suppressions=none /suppressions=reason /' tools/check_changes.sh > "$work/new.sh" &&
    cat "$work/new.sh" > tools/check_changes.sh && git add -A
try 'suppressions with a reason are allowed' pass '' git commit -qm setting
echo 'int x; // NOLINT(some-check)' > b.cpp && git add -A
try 'a suppression without a reason' stop 'b.cpp:1' git commit -qm lint
printf 'int x; // NOLINT(some-check): the library needs this name\n' > b.cpp
printf 'x = 1  # noqa: E501, F401\n' > b.py && git add -A
try 'noqa without a reason, NOLINT with one' stop 'b.py:1' git commit -qm lint
printf 'x = 1  # noqa: E501  the address is one word\ny = f()  # ty: ignore[no-matching-overload]  wrong stub\n' > b.py
printf '// oxlint-disable-next-line typescript/no-explicit-any\nf();\n' > b.ts && git add -A
try 'a suppression in TypeScript without a reason' stop 'b.ts:1' git commit -qm lint
printf '// oxlint-disable-next-line typescript/no-explicit-any -- the library has no types\nf();\n' > b.ts
printf '// @ts-expect-error: the stub is wrong\ng();\n' >> b.ts
git add -A
try 'suppressions with reasons' pass '' git commit -qm lint

# the lines "-- x" and "++ x" look like the head of a file in the output of git diff
printf 'a\n-- x\nb\n' > c.sql && git add -A && git commit -qm sql
printf 'a\n++ x\n%s HEAD\nb\n' '<<<<<<<' > c.sql && git add -A
try 'a conflict marker' stop 'c.sql:3' git commit -qm conflict
undo

mkdir -p .agents/skills/demo
printf -- '---\nname: demo\ndescription: one\n---\ntext\n' > .agents/skills/demo/SKILL.md
git add -A
try 'a skill that AGENTS.md does not name' stop 'does not name' git commit -qm skill
printf -- '- \140demo\140 (.agents/skills/demo/SKILL.md): never\n' >> AGENTS.md && git add -A
try 'a skill that AGENTS.md names' pass '' git commit -qm skill
mkdir -p .claude/skills/demo && cp .agents/skills/demo/SKILL.md .claude/skills/demo/ && git add -A
try 'a second copy of a skill for one agent' stop '.claude/skills/demo/SKILL.md' git commit -qm copy
undo
mkdir -p sub && echo 'other rules' > sub/CLAUDE.md && git add -A
try 'rules for one agent only' stop 'sub/CLAUDE.md' git commit -qm claude
undo
echo 'other rules' > GEMINI.md && git add -A
try 'vendor rules file (GEMINI.md)' stop 'GEMINI.md' git commit -qm gemini
undo
echo 'local notes' > AGENTS.local.md && git add -A
try 'local agent notes' stop 'AGENTS.local.md' git commit -qm local
undo
awk 'BEGIN { for (i = 0; i < 400; i++) print "a rule that is much too long for the file of the rules and says little" }' \
    >> AGENTS.md && git add -A
try 'too long rules' stop 'AGENTS.md' git commit -qm rules
undo

try 'an agent without the co-author line' stop 'Co-Authored-By' \
    env CLAUDECODE=1 git commit -q --allow-empty -m agent
try 'an agent with an unverified github noreply address' stop 'numeric ID' \
    env CLAUDECODE=1 git commit -q --allow-empty -m agent -m 'Co-Authored-By: An Agent <agent@users.noreply.github.com>'
try 'an agent with a verified github bot noreply address' pass '' \
    env CLAUDECODE=1 git commit -q --allow-empty -m agent -m 'Co-Authored-By: Copilot <223556219+Copilot@users.noreply.github.com>'
try 'an agent with it' pass '' \
    env CLAUDECODE=1 git commit -q --allow-empty -m agent -m 'Co-Authored-By: An Agent <agent@example.org>'

git switch -qc topic && echo topic > topic.txt && git add -A && git commit -qm topic
git switch -q main && echo main > main.txt && git add -A && git commit -qm main
try 'a merge, by an agent' pass '' env CLAUDECODE=1 git merge -q --no-edit topic
git switch -qc other && echo other > main.txt && git commit -qam other
git switch -q main && echo mine > main.txt && git commit -qam mine
git merge -q other >/dev/null 2>&1
git add -A
try 'a merge with its conflict left in' stop 'main.txt:1' git commit -q --no-edit
echo both > main.txt && git add -A
try 'a merge with its conflict solved' pass '' git commit -q --no-edit

# as in the CI
try 'the range since a commit' pass '' sh tools/check_changes.sh HEAD~2
try 'everything' pass '' sh tools/check_changes.sh --all
echo 'A=1' > .env && git add -A && git commit -qnm 'past the hook'
try 'the CI finds what went past the hook' stop '.env' sh tools/check_changes.sh HEAD~1
try 'an unknown base is no silent pass' stop '' sh tools/check_changes.sh 1234567
git reset -q --hard HEAD~1

git init -q --bare "$work/server" && git remote add origin "$work/server"
try 'the first push' pass '' git push -q origin main
git commit -q --allow-empty -m next
try 'a push forward' pass '' git push -q origin main
git reset -q --hard HEAD~1 && git commit -q --allow-empty -m rewritten
try 'a force push of main' stop 'would remove' git push -q --force origin main
try 'the deletion of main' stop 'would be deleted' git push -q origin :main
git push -q origin main~1:refs/heads/topic
try 'a force push of a topic branch' pass '' git push -q --force origin main:topic

only_format="$setup/scripts/only_format.sh"
printf 'int f(){return 1;}\n' > f.cpp && git add -A && git commit -qm f
printf 'int f() {\n    return 1;\n}\n' > f.cpp && git commit -qam format
try 'only the format changed' pass '1 files' sh "$only_format" HEAD
printf 'int f() {\n    return 2;\n}\n' > f.cpp && git commit -qam more
try 'more than the format changed' stop 'f.cpp' sh "$only_format" HEAD
if command -v uv >/dev/null; then
    printf "def f(a):\n  '''Text.\n  more'''\n  return ['a',\n   a]\n" > f.py && git add -A && git commit -qm py
    printf 'def f(a):\n    """Text.\n    more"""\n    return ["a", a]\n' > f.py && git commit -qam format
    try 'only the format of a Python file' pass '1 files' sh "$only_format" HEAD
    printf 'def f(a):\n    """Text.\n    more"""\n    return ["b", a]\n' > f.py && git commit -qam more
    try 'more than that in a Python file' stop 'f.py' sh "$only_format" HEAD
fi

echo "$failed failed"
exit "$failed"
