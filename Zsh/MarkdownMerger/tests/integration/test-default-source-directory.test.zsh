#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# No directory argument: use the current working directory
# --------------------------------------------------

CURRENT_SOURCE="$WORK_DIR/current working directory"
CURRENT_OUTPUT="$CURRENT_SOURCE/current working directory Markdown Merged"
CURRENT_DOCUMENT="$CURRENT_OUTPUT/currentworkingdirectoryMarkdownContext.md"

mkdir -p "$CURRENT_SOURCE/nested"

printf '%s\n' '# Root document' 'CURRENT_DIRECTORY_ROOT_MARKER' \
    > "$CURRENT_SOURCE/root.md"

printf '%s\n' '# Nested document' 'CURRENT_DIRECTORY_NESTED_MARKER' \
    > "$CURRENT_SOURCE/nested/child.md"

CURRENT_LOG="$WORK_DIR/current-directory.log"

if (
    cd "$CURRENT_SOURCE" &&
    zsh -f "$SCRIPT_PATH"
) > "$CURRENT_LOG" 2>&1; then
    CURRENT_EXIT_CODE=0
else
    CURRENT_EXIT_CODE=$?
fi

assert_equal 0 "$CURRENT_EXIT_CODE"
assert_directory_exists "$CURRENT_OUTPUT"
assert_file_exists "$CURRENT_DOCUMENT"

if [[ -f "$CURRENT_DOCUMENT" ]]; then
    CURRENT_CONTENT="$(cat "$CURRENT_DOCUMENT")"
else
    CURRENT_CONTENT=""
fi

assert_contains 'CURRENT_DIRECTORY_ROOT_MARKER' "$CURRENT_CONTENT"
assert_not_contains 'CURRENT_DIRECTORY_NESTED_MARKER' "$CURRENT_CONTENT"

# --------------------------------------------------
# A source path with trailing slashes is accepted
# --------------------------------------------------

TRAILING_SOURCE="$WORK_DIR/trailing slash source"
TRAILING_OUTPUT="$TRAILING_SOURCE/trailing slash source Markdown Merged"
TRAILING_DOCUMENT="$TRAILING_OUTPUT/trailingslashsourceMarkdownContext.md"

mkdir -p "$TRAILING_SOURCE"

printf '%s\n' '# Trailing slash document' 'TRAILING_SLASH_MARKER' \
    > "$TRAILING_SOURCE/input.md"

TRAILING_LOG="$WORK_DIR/trailing-slashes.log"

if zsh -f "$SCRIPT_PATH" "$TRAILING_SOURCE///" \
    > "$TRAILING_LOG" 2>&1; then
    TRAILING_EXIT_CODE=0
else
    TRAILING_EXIT_CODE=$?
fi

assert_equal 0 "$TRAILING_EXIT_CODE"
assert_directory_exists "$TRAILING_OUTPUT"
assert_file_exists "$TRAILING_DOCUMENT"

if [[ -f "$TRAILING_DOCUMENT" ]]; then
    TRAILING_CONTENT="$(cat "$TRAILING_DOCUMENT")"
else
    TRAILING_CONTENT=""
fi

assert_contains 'TRAILING_SLASH_MARKER' "$TRAILING_CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
