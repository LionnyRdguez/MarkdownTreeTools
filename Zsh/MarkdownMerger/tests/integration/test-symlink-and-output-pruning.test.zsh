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

SOURCE_DIR="$WORK_DIR/symlink-pruning"
NESTED_DIR="$SOURCE_DIR/nested"
OLD_OUTPUT_DIR="$NESTED_DIR/previous Markdown Merged"

EXTERNAL_DIR="$WORK_DIR/external"
EXTERNAL_FILE="$EXTERNAL_DIR/external.md"

OUTPUT_DIR="$SOURCE_DIR/symlink-pruning Markdown Merged"
DOCUMENT="$OUTPUT_DIR/symlink-pruningMarkdownContextTree.md"

mkdir -p "$NESTED_DIR" "$OLD_OUTPUT_DIR" "$EXTERNAL_DIR"

printf '%s\n' '# Root document' 'ROOT_DOCUMENT_MARKER' \
    > "$SOURCE_DIR/root.md"

printf '%s\n' '# Nested document' 'NESTED_DOCUMENT_MARKER' \
    > "$NESTED_DIR/child.md"

printf '%s\n' '# Previous output' 'OLD_OUTPUT_MARKER' \
    > "$OLD_OUTPUT_DIR/old.md"

printf '%s\n' '# External document' 'EXTERNAL_DIRECTORY_MARKER' \
    > "$EXTERNAL_FILE"

# --------------------------------------------------
# Symbolic links
# --------------------------------------------------

ln -s "$EXTERNAL_FILE" "$SOURCE_DIR/external-file.md"
ln -s "$EXTERNAL_DIR" "$SOURCE_DIR/external-directory"

# --------------------------------------------------
# Execute recursively
# --------------------------------------------------

LOG="$WORK_DIR/symlink-pruning.log"

if zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" > "$LOG" 2>&1; then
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

# Valid regular files must be included.
assert_contains 'ROOT_DOCUMENT_MARKER' "$CONTENT"
assert_contains 'NESTED_DOCUMENT_MARKER' "$CONTENT"

# Symbolic links and previous output directories must be excluded.
assert_not_contains 'EXTERNAL_DIRECTORY_MARKER' "$CONTENT"
assert_not_contains 'OLD_OUTPUT_MARKER' "$CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
