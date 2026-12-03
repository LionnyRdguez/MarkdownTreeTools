#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

ZSH_BIN="$(command -v zsh)"
REAL_SORT="$(command -v sort)"

typeset -a REQUIRED_DEPENDENCIES
REQUIRED_DEPENDENCIES=(
    find sort mktemp mkdir mv rm rmdir cat tail od
)

# --------------------------------------------------
# Build an isolated PATH containing the dependencies
# except the one selected for each test.
# --------------------------------------------------

build_restricted_path() {
    local destination="$1"
    local missing_dependency="$2"
    local unsupported_sort="$3"
    local dependency
    local real_command

    mkdir -p "$destination"

    for dependency in "${REQUIRED_DEPENDENCIES[@]}"; do
        if [[ "$dependency" == "$missing_dependency" ]]; then
            continue
        fi

        if [[ "$dependency" == "sort" && "$unsupported_sort" == "1" ]]; then
            cat > "$destination/sort" <<'MOCK'
#!/bin/sh

if [ "$1" = "-z" ]; then
    printf 'mock sort: -z is unsupported\n' >&2
    exit 1
fi

exec "$MM_TEST_REAL_SORT" "$@"
MOCK
            chmod +x "$destination/sort"
            continue
        fi

        real_command="$(command -v "$dependency")"

        if [[ -z "$real_command" ]]; then
            print -u2 -r -- "Cannot locate real dependency: $dependency"
            return 1
        fi

        ln -s "$real_command" "$destination/$dependency"
    done

    return 0
}

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_dependency_case() {
    local restricted_path="$1"
    local source_dir="$2"
    local log_file="$3"

    if PATH="$restricted_path" \
        MM_TEST_REAL_SORT="$REAL_SORT" \
        "$ZSH_BIN" -f "$SCRIPT_PATH" "$source_dir" \
        > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# Scenario 1: missing GNU find
# --------------------------------------------------

FIND_SOURCE="$WORK_DIR/missing-find"
FIND_OUTPUT="$FIND_SOURCE/missing-find Markdown Merged"
FIND_PATH="$WORK_DIR/path-without-find"

mkdir -p "$FIND_SOURCE"
printf '%s\n' '# Find dependency test' > "$FIND_SOURCE/input.md"

build_restricted_path "$FIND_PATH" "find" "0" || exit 1

run_dependency_case "$FIND_PATH" \
    "$FIND_SOURCE" "$WORK_DIR/missing-find.log"

FIND_LOG="$(cat "$WORK_DIR/missing-find.log")"

assert_equal 2 "$RUN_EXIT_CODE"
assert_contains 'required dependency not found: find' "$FIND_LOG"
assert_directory_not_exists "$FIND_OUTPUT"

# --------------------------------------------------
# Scenario 2: missing GNU od
# --------------------------------------------------

OD_SOURCE="$WORK_DIR/missing-od"
OD_OUTPUT="$OD_SOURCE/missing-od Markdown Merged"
OD_PATH="$WORK_DIR/path-without-od"

mkdir -p "$OD_SOURCE"
printf '%s\n' '# Od dependency test' > "$OD_SOURCE/input.md"

build_restricted_path "$OD_PATH" "od" "0" || exit 1

run_dependency_case "$OD_PATH" \
    "$OD_SOURCE" "$WORK_DIR/missing-od.log"

OD_LOG="$(cat "$WORK_DIR/missing-od.log")"

assert_equal 2 "$RUN_EXIT_CODE"
assert_contains 'required dependency not found: od' "$OD_LOG"
assert_directory_not_exists "$OD_OUTPUT"

# --------------------------------------------------
# Scenario 3: sort does not support NUL delimiters
# --------------------------------------------------

SORT_SOURCE="$WORK_DIR/unsupported-sort"
SORT_OUTPUT="$SORT_SOURCE/unsupported-sort Markdown Merged"
SORT_PATH="$WORK_DIR/path-with-unsupported-sort"

mkdir -p "$SORT_SOURCE"
printf '%s\n' '# Sort dependency test' > "$SORT_SOURCE/input.md"

build_restricted_path "$SORT_PATH" "" "1" || exit 1

run_dependency_case "$SORT_PATH" \
    "$SORT_SOURCE" "$WORK_DIR/unsupported-sort.log"

SORT_LOG="$(cat "$WORK_DIR/unsupported-sort.log")"

assert_equal 2 "$RUN_EXIT_CODE"
assert_contains 'version does not support -z' "$SORT_LOG"
assert_directory_not_exists "$SORT_OUTPUT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
