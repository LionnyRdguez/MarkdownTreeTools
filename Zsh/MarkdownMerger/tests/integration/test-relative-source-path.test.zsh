#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/relative source"
RUNNER_DIR="$WORK_DIR/runner"

OUTPUT_DIR="$SOURCE_DIR/relative source Markdown Merged"
DOCUMENT="$OUTPUT_DIR/relativesourceMarkdownContextTree.md"

mkdir -p "$SOURCE_DIR/nested" "$RUNNER_DIR"

printf '%s\n' '# Root document' 'RELATIVE_ROOT_MARKER' \
    > "$SOURCE_DIR/root.md"

printf '%s\n' '# Nested document' 'RELATIVE_NESTED_MARKER' \
    > "$SOURCE_DIR/nested/child.md"

# --------------------------------------------------
# Execute using a relative path containing ".."
# --------------------------------------------------

RELATIVE_ARGUMENT="../relative source"

LOG="$WORK_DIR/relative-source.log"

if (
    cd "$RUNNER_DIR" &&
    zsh -f "$SCRIPT_PATH" --tree "$RELATIVE_ARGUMENT"
) > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

assert_equal 0 "$EXIT_CODE"
assert_directory_exists "$OUTPUT_DIR"
assert_file_exists "$DOCUMENT"

# --------------------------------------------------
# Inspect generated document
# --------------------------------------------------

if [[ -f "$DOCUMENT" ]]; then
    CONTENT="$(cat "$DOCUMENT")"
    FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DOCUMENT")"
else
    CONTENT=""
    FILE_COUNT=0
fi

assert_equal 2 "$FILE_COUNT"

assert_contains 'RELATIVE_ROOT_MARKER' "$CONTENT"
assert_contains 'RELATIVE_NESTED_MARKER' "$CONTENT"

assert_contains 'SOURCE: {"path":"root.md"}' "$CONTENT"
assert_contains 'SOURCE: {"path":"nested/child.md"}' "$CONTENT"

assert_contains 'Source directory: relative source' "$CONTENT"
assert_contains 'Collection mode: Recursive' "$CONTENT"
assert_contains 'Collection status: COMPLETE' "$CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
