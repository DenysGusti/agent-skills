#!/bin/sh
# The rules of a change that no compiler or linter checks. The git hook pre-commit runs it on what is staged, the CI on
# a pull request and on the whole main branch; the same script, so both say the same.
# usage: tools/check_changes.sh                 what is staged
#        tools/check_changes.sh <base commit>   what HEAD changed since it left <base commit>
#        tools/check_changes.sh --all           every file of HEAD
max_kb=1000            # a larger file: Git LFS, or "<path> allow-large" in .gitattributes with the reason above it
suppressions=none      # none: no warning is silenced in a source file, a rule is left out in the configuration;
                       # reason: allowed with its reason in the same line (a project that still has old ones)
max_rules=24000        # bytes of AGENTS.md: Antigravity cuts a longer rule file

cd "$(git rev-parse --show-toplevel)" || exit 1
case $1 in
    '') set -- --cached ;;
    --all) set -- "$(git hash-object -t tree /dev/null)" HEAD ;;      # against the empty tree
    *) base=$(git merge-base "$1" HEAD) || { echo "no common commit of $1 and HEAD (a shallow clone?)"; exit 1; }
       set -- "$base" HEAD ;;
esac
# the options undo what a user's own git settings could change in the output
changes() { git -c core.quotePath=false diff --no-color --no-ext-diff --no-renames "$@"; }
failed=0
report() { printf '%s:\n%s\n' "$1" "$2"; failed=1; }

files=$(changes --name-only --diff-filter=ACMT "$@") || exit 1

private=$(printf '%s\n' "$files" | grep -iE \
    -e '(^|/)(\.env(\..+)?|credentials\.json|\.netrc|\.pypirc|id_(rsa|dsa|ecdsa|ed25519))$' \
    -e '\.(p12|pfx|jks|keystore|kdbx)$' \
    -e '(^|/)(private-words\.txt|CMakeUserPresets\.json|\.claude/settings\.local\.json|CLAUDE\.local\.md|AGENTS\.local\.md)$' |
    grep -viE '\.(example|sample|template)$')
[ -z "$private" ] || report 'secrets or settings of one computer, not for the repository' "$private"

# the sizes of all files with one call of git: one call per file takes minutes on Windows
large=$(git -c core.quotePath=false ls-files -s | awk '$1 != 160000 { id = $2; sub(/^[^\t]*\t/, ""); print id, $0 }' |
    git cat-file --batch-check='%(objectsize) %(rest)' | awk -v max=$((max_kb * 1000)) '$1 > max' |
    while read -r size file; do
    printf '%s\n' "$files" | grep -qxF -- "$file" || continue
    case $(git check-attr --cached allow-large -- "$file") in *': set') continue ;; esac
    echo "$file: $((size / 1000)) kB"
done)
[ -z "$large" ] || report "files over $max_kb kB (git keeps them for ever, also after they are deleted)" "$large"

# the added lines as <file>:<line>:<text>
added=$(changes -U0 --src-prefix=a/ --dst-prefix=b/ "$@" | LC_ALL=C tr -d '\r\000' | LC_ALL=C awk '
    function count(part,   n) { return split(part, n, ",") > 1 ? n[2] : 1 }
    old + new == 0 && /^\+\+\+ / { file = substr($0, 7); sub(/\t$/, "", file) }
    old + new == 0 && /^@@ /     { old = count($2); new = count($3); split($3, at, ","); line = substr(at[1], 2); next }
    old > 0 && /^-/              { old--; next }
    new > 0 && /^\+/             { new--; print file ":" line++ ":" substr($0, 2) }') || exit 1
# grep ends with 1 when it finds nothing, with 2 when it could not search: that is no pass
matching() { printf '%s\n' "$added" | LC_ALL=C grep -E -e "$1" || [ $? -eq 1 ] || echo 'the search itself:failed'; }

# the forms of well-known keys only: this does not replace a scanner of the whole history (gitleaks). The place is
# printed, not the key: the output of the CI may be public
keys='-----BEGIN ([A-Z]+ )*PRIVATE KEY|(AKIA|ASIA)[0-9A-Z]{16}|gh[pousr]_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{40}'
keys="$keys|sk-(ant|proj)-[0-9A-Za-z_-]{20}|xox[abprs]-[0-9A-Za-z-]{10}|AIza[0-9A-Za-z_-]{35}|glpat-[0-9A-Za-z_-]{20}"
found=$(matching "$keys" | cut -d: -f1,2)
[ -z "$found" ] || report 'looks like a key (one that was ever pushed is replaced, not only deleted)' "$found"

# words of this project that must not get in, one pattern per line, in a file that is not in git; the word is not printed
if [ -s private-words.txt ]; then
    words=$(tr -d '\r' < private-words.txt | grep -v '^$')
    hits=$(printf '%s\n' "$added" | grep -iE -e "$words") || [ $? -eq 1 ] || hits='private-words.txt:has a wrong pattern'
    found=$(printf '%s\n' "$hits" | cut -d: -f1,2)
    [ -z "$found" ] || report 'has a word of private-words.txt' "$found"
fi

conflicts=$(matching '^[^:]*:[0-9]+:(<<<<<<< |>>>>>>> )')
[ -z "$conflicts" ] || report 'conflict markers' "$conflicts"

# a warning is not silenced in a source file, or it says why, in the same line, after the name of the rule
marks='NOLINT(NEXTLINE|BEGIN)?(\([^)]*\))?|clang-format off|# *pragma +warning *\( *disable *:[ 0-9]*\)'
marks="$marks|# *noqa(: *[A-Z]+[0-9]+([, ]+[A-Z]+[0-9]+)*)?|fmt: *(off|skip)|# *(type|ty|pyright): *ignore(\[[^]]*\])?"
marks="$marks|(ox|es)lint-disable(-next-line|-line)?( +[@a-z0-9/-]+(, *[@a-z0-9/-]+)*)?|@ts-(ignore|expect-error|nocheck)"
marks="$marks|# *pragma +(GCC|clang) +diagnostic +ignored( *\"[^\"]*\")?"
# clippy itself asks for the reason of an attribute, which may stand in its next line
[ "$suppressions" != none ] || marks="$marks|#!?\[ *(allow|expect) *\("
bare=$(printf '%s\n' "$added" | marks=$marks suppressions=$suppressions LC_ALL=C awk '
    /^[^:]*\.(md|rst|txt):/ || /^tools\/check_changes\.sh:/ { next }
    match($0, ENVIRON["marks"]) {
        if (ENVIRON["suppressions"] == "none") { print; next }
        why = substr($0, RSTART + RLENGTH); gsub(/[^A-Za-z]/, "", why); if (length(why) < 3) print }') || exit 1
if [ "$suppressions" = none ]; then what='a warning silenced in a source file (correct the cause, or leave the rule out in the configuration)'
else what='a suppressed warning without its reason in the same line'; fi
[ -z "$bare" ] || report "$what" "$bare"

# without the bit Linux and macOS skip a hook with no more than a hint; a commit on Windows does not set it
no_bit=$(git ls-files -s .githooks | grep '^100644' | cut -f2)
[ -z "$no_bit" ] || report 'hooks that are not executable (git update-index --chmod=+x <file>)' "$no_bit"

# counted with the two bytes of a Windows line end
rules=$(git show :AGENTS.md 2>/dev/null | tr -d '\r' | LC_ALL=C awk '{ n += length($0) + 2 } END { print n + 0 }')
[ "$rules" -le $max_rules ] || \
    report 'too long, an agent would read only its start' "AGENTS.md: $rules of $max_rules bytes"

# what was left open in the template, an agent would read as a rule
open=$(matching '^AGENTS\.md:[0-9]+:.*<[A-Z][A-Z]')
[ -z "$open" ] || report 'a place of the template that is not filled in yet (a name in <...> is written in small letters)' "$open"

# rules live once in AGENTS.md and skills once in .agents/skills, so every coding agent sees the same thing
one_agent=$(git ls-files | grep -E '(^|/)(CLAUDE\.md$|GEMINI\.md$|\.cursorrules$|\.windsurfrules$|\.clinerules$|\.claude/skills/|\.cursor/rules/|\.github/copilot-instructions\.md$)')
[ -z "$one_agent" ] || report 'for one agent only (rules: AGENTS.md, skills: .agents/skills)' "$one_agent"
# Claude Code does not look into .agents/skills: it finds a skill by its name in AGENTS.md
unnamed=$(git ls-files '.agents/skills/*/SKILL.md' | cut -d/ -f3 | while IFS= read -r skill; do
    git show :AGENTS.md 2>/dev/null | grep -qF "\`$skill\`" || echo "$skill"
done)
[ -z "$unnamed" ] || report 'skills that AGENTS.md does not name' "$unnamed"

exit $failed
