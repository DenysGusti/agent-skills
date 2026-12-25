#!/bin/sh
# Proves that a commit changed only the format: every changed file is the same text as before when all whitespace is
# left out; a Python file has the same syntax tree (a formatter there also changes quotes, commas and brackets).
# usage: only_format.sh <commit> [<characters to leave out too>]     '{}' for a formatter that adds braces
# Prints the files that differ in more and ends with 1. What it cannot see: whitespace inside a string, and the order
# of includes when it was changed (reported as a difference).
commit=$(git rev-parse --verify "$1^{commit}") || exit 2
skip="[:space:]$2"
trees_equal='
import ast, subprocess, sys

def tree(commit, path):
    text = subprocess.run(["git", "show", f"{commit}:{path}"], check=True, capture_output=True).stdout
    root = ast.parse(text)
    for node in ast.walk(root):  # a formatter indents docstrings anew
        body = getattr(node, "body", None)
        if isinstance(body, list) and body and isinstance(body[0], ast.Expr):
            value = getattr(body[0], "value", None)
            if isinstance(value, ast.Constant) and isinstance(value.value, str):
                value.value = value.value.split()
    return ast.dump(root)

sys.exit(tree(sys.argv[1] + "^", sys.argv[2]) != tree(sys.argv[1], sys.argv[2]))
'
other=$(git diff --name-status --no-renames --diff-filter=ADT "$commit^" "$commit")
different=$(git -c core.quotePath=false diff --name-only --no-renames --diff-filter=M "$commit^" "$commit" |
    while IFS= read -r file; do
        case $file in
            *.py) uv run --no-project --quiet python -I -c "$trees_equal" "$commit" "$file" </dev/null ;;
            *) [ "$(git show "$commit^:$file" | tr -d "$skip" | git hash-object --stdin)" = \
                 "$(git show "$commit:$file" | tr -d "$skip" | git hash-object --stdin)" ] ;;
        esac || echo "$file"
    done)
if [ -n "$other$different" ]; then
    printf 'more than the format changed:\n%s\n' "$other${other:+${different:+
}}$different"
    exit 1
fi
echo "only the format changed: $(git diff --name-only "$commit^" "$commit" | wc -l | tr -d ' ') files"
