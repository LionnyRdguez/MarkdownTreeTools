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

SOURCE_DIR="$WORK_DIR/file-filtering"
OUTPUT_DIR="$SOURCE_DIR/file-filtering Markdown Merged"
DOCUMENT="$OUTPUT_DIR/file-filteringMarkdownContextTree.md"

mkdir -p "$SOURCE_DIR" || exit 2

command cp -R "$TEST_DIR/fixtures/file-filtering/." "$SOURCE_DIR/" ||
    exit 2

# --------------------------------------------------
# Execute recursively
# --------------------------------------------------

LOG="$WORK_DIR/file-filtering.log"

if zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

assert_equal 0 "$EXIT_CODE"
assert_directory_exists "$OUTPUT_DIR"
assert_file_exists "$DOCUMENT"

# --------------------------------------------------
# Inspect collected files
# --------------------------------------------------

if [[ -f "$DOCUMENT" ]]; then
    CONTENT="$(cat "$DOCUMENT")"
    FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DOCUMENT")"
else
    CONTENT=""
    FILE_COUNT=0
fi

assert_equal 5 "$FILE_COUNT"

# All supported extension variants must be included.
assert_contains 'VALID_LOWER_MD_MARKER' "$CONTENT"
assert_contains 'VALID_LOWER_MARKDOWN_MARKER' "$CONTENT"
assert_contains 'VALID_UPPER_MD_MARKER' "$CONTENT"
assert_contains 'VALID_MIXED_MARKDOWN_MARKER' "$CONTENT"
assert_contains 'VALID_NESTED_MD_MARKER' "$CONTENT"

# Unsupported extensions must be excluded.
assert_not_contains 'INVALID_TXT_MARKER' "$CONTENT"
assert_not_contains 'INVALID_MDX_MARKER' "$CONTENT"
assert_not_contains 'INVALID_BACKUP_MARKER' "$CONTENT"
assert_not_contains 'INVALID_NO_EXTENSION_MARKER' "$CONTENT"

# Hidden files and directories must be excluded.
assert_not_contains 'HIDDEN_FILE_MARKER' "$CONTENT"
assert_not_contains 'HIDDEN_DIR_MARKER' "$CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
