#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

MOCK_BIN="$WORK_DIR/mock-bin"
mkdir -p "$MOCK_BIN"

REAL_SORT="$(command -v sort)"

# --------------------------------------------------
# Mock sort: mutate one source path after the manifest
# has been sorted but before Markdown Merger reads it.
# --------------------------------------------------

cat > "$MOCK_BIN/sort" <<'MOCK'
#!/bin/sh

# Detect the final manifest sort, not the dependency capability check.
IS_MANIFEST_SORT=0

for argument do
    case "$argument" in
        */manifest-sorted)
            IS_MANIFEST_SORT=1
            ;;
    esac
done

# Perform the actual sorting first.
"$MM_TEST_REAL_SORT" "$@" || exit $?

# Mutate the source only after the complete manifest has been sorted.
if [ "$IS_MANIFEST_SORT" -eq 1 ] &&
   [ -n "$MM_TEST_SORT_MUTATE_PATH" ] &&
   [ ! -e "$MM_TEST_SORT_MARKER" ]; then

    case "$MM_TEST_SORT_MUTATION" in
        disappear)
            rm -f -- "$MM_TEST_SORT_MUTATE_PATH" || exit 1
            ;;
        symlink)
            rm -f -- "$MM_TEST_SORT_MUTATE_PATH" || exit 1
            ln -s -- "$MM_TEST_SORT_SYMLINK_TARGET" \
                "$MM_TEST_SORT_MUTATE_PATH" || exit 1
            ;;
        *)
            printf 'Unknown mutation mode\n' >&2
            exit 1
            ;;
    esac

    : > "$MM_TEST_SORT_MARKER"
fi
MOCK

chmod +x "$MOCK_BIN/sort"

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_mutated_case() {
    local log_file="$1"
    local mutate_path="$2"
    local marker_file="$3"
    local mutation="$4"
    local symlink_target="$5"
    shift 5

    if PATH="$MOCK_BIN:$PATH" \
        MM_TEST_REAL_SORT="$REAL_SORT" \
        MM_TEST_SORT_MUTATE_PATH="$mutate_path" \
        MM_TEST_SORT_MARKER="$marker_file" \
        MM_TEST_SORT_MUTATION="$mutation" \
        MM_TEST_SORT_SYMLINK_TARGET="$symlink_target" \
        zsh -f "$SCRIPT_PATH" "$@" > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# Scenario 1: a file disappears after manifest creation
# --continue must skip it and preserve usable files.
# --------------------------------------------------

DISAPPEAR_SOURCE="$WORK_DIR/disappearing-source"
DISAPPEAR_FILE="$DISAPPEAR_SOURCE/a-disappearing.md"
DISAPPEAR_OUTPUT="$DISAPPEAR_SOURCE/disappearing-source Markdown Merged"
DISAPPEAR_DOCUMENT="$DISAPPEAR_OUTPUT/disappearing-sourceMarkdownContextTree.md"
DISAPPEAR_MARKER="$WORK_DIR/disappear-mutation-called"

mkdir -p "$DISAPPEAR_SOURCE"

printf '%s\n' '# Disappearing file' 'DISAPPEARING_FILE_MARKER' \
    > "$DISAPPEAR_FILE"

printf '%s\n' '# Remaining file' 'DISAPPEAR_REMAINING_MARKER' \
    > "$DISAPPEAR_SOURCE/z-remaining.md"

run_mutated_case \
    "$WORK_DIR/disappear.log" \
    "$DISAPPEAR_FILE" \
    "$DISAPPEAR_MARKER" \
    disappear \
    "" \
    --continue --tree "$DISAPPEAR_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$DISAPPEAR_MARKER"
assert_file_not_exists "$DISAPPEAR_FILE"
assert_file_exists "$DISAPPEAR_DOCUMENT"

if [[ -f "$DISAPPEAR_DOCUMENT" ]]; then
    DISAPPEAR_CONTENT="$(cat "$DISAPPEAR_DOCUMENT")"
else
    DISAPPEAR_CONTENT=""
fi

assert_contains 'DISAPPEAR_REMAINING_MARKER' "$DISAPPEAR_CONTENT"
assert_not_contains 'DISAPPEARING_FILE_MARKER' "$DISAPPEAR_CONTENT"
assert_contains 'Collection status: PARTIAL' "$DISAPPEAR_CONTENT"
assert_contains '"type":"file-disappeared"' "$DISAPPEAR_CONTENT"
assert_contains '"path":"a-disappearing.md"' "$DISAPPEAR_CONTENT"
assert_contains 'Files included: 1' "$DISAPPEAR_CONTENT"
assert_contains 'Files skipped: 1' "$DISAPPEAR_CONTENT"

# --------------------------------------------------
# Scenario 2: a regular file becomes a symbolic link
# --continue must not follow the new link.
# --------------------------------------------------

SYMLINK_SOURCE="$WORK_DIR/symlink-source"
SYMLINK_FILE="$SYMLINK_SOURCE/a-becomes-link.md"
SYMLINK_TARGET="$WORK_DIR/external-target.md"
SYMLINK_OUTPUT="$SYMLINK_SOURCE/symlink-source Markdown Merged"
SYMLINK_DOCUMENT="$SYMLINK_OUTPUT/symlink-sourceMarkdownContextTree.md"
SYMLINK_MARKER="$WORK_DIR/symlink-mutation-called"

mkdir -p "$SYMLINK_SOURCE"

printf '%s\n' '# Original file' 'REPLACED_FILE_MARKER' \
    > "$SYMLINK_FILE"

printf '%s\n' '# External target' 'EXTERNAL_TARGET_MARKER' \
    > "$SYMLINK_TARGET"

printf '%s\n' '# Remaining file' 'SYMLINK_REMAINING_MARKER' \
    > "$SYMLINK_SOURCE/z-remaining.md"

run_mutated_case \
    "$WORK_DIR/symlink.log" \
    "$SYMLINK_FILE" \
    "$SYMLINK_MARKER" \
    symlink \
    "$SYMLINK_TARGET" \
    --continue --tree "$SYMLINK_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$SYMLINK_MARKER"

if [[ -L "$SYMLINK_FILE" ]]; then
    SYMLINK_STATUS=1
else
    SYMLINK_STATUS=0
fi

assert_equal 1 "$SYMLINK_STATUS"
assert_file_exists "$SYMLINK_DOCUMENT"

if [[ -f "$SYMLINK_DOCUMENT" ]]; then
    SYMLINK_CONTENT="$(cat "$SYMLINK_DOCUMENT")"
else
    SYMLINK_CONTENT=""
fi

assert_contains 'SYMLINK_REMAINING_MARKER' "$SYMLINK_CONTENT"
assert_not_contains 'REPLACED_FILE_MARKER' "$SYMLINK_CONTENT"
assert_not_contains 'EXTERNAL_TARGET_MARKER' "$SYMLINK_CONTENT"
assert_contains 'Collection status: PARTIAL' "$SYMLINK_CONTENT"
assert_contains '"type":"not-a-regular-file"' "$SYMLINK_CONTENT"
assert_contains '"path":"a-becomes-link.md"' "$SYMLINK_CONTENT"

# --------------------------------------------------
# Scenario 3: strict mode encounters a disappeared file
# Processing must abort without creating output.
# --------------------------------------------------

STRICT_SOURCE="$WORK_DIR/strict-disappearing-source"
STRICT_FILE="$STRICT_SOURCE/only-file.md"
STRICT_OUTPUT="$STRICT_SOURCE/strict-disappearing-source Markdown Merged"
STRICT_DOCUMENT="$STRICT_OUTPUT/strict-disappearing-sourceMarkdownContextTree.md"
STRICT_MARKER="$WORK_DIR/strict-disappear-mutation-called"

mkdir -p "$STRICT_SOURCE"

printf '%s\n' '# Disappearing file' 'STRICT_DISAPPEARING_MARKER' \
    > "$STRICT_FILE"

run_mutated_case \
    "$WORK_DIR/strict-disappear.log" \
    "$STRICT_FILE" \
    "$STRICT_MARKER" \
    disappear \
    "" \
    --tree "$STRICT_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$STRICT_MARKER"
assert_file_not_exists "$STRICT_FILE"
assert_directory_not_exists "$STRICT_OUTPUT"
assert_file_not_exists "$STRICT_DOCUMENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
