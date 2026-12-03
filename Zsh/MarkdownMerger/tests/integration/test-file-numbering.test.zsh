#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Create twelve Markdown files
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/file-numbering"
OUTPUT_DIR="$SOURCE_DIR/file-numbering Markdown Merged"
DOCUMENT="$OUTPUT_DIR/file-numberingMarkdownContextTree.md"

mkdir -p "$SOURCE_DIR"

for number in {1..12}; do
    printf -v FILE_NUMBER '%02d' "$number"

    printf '%s\n' \
        "# Document $FILE_NUMBER" \
        "FILE_${FILE_NUMBER}_MARKER" \
        > "$SOURCE_DIR/file-$FILE_NUMBER.md"
done

# --------------------------------------------------
# Execute recursively
# --------------------------------------------------

LOG="$WORK_DIR/file-numbering.log"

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
    BEGIN_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DOCUMENT")"
    END_COUNT="$(grep -c 'MARKDOWNMERGER - END FILE' "$DOCUMENT")"
else
    CONTENT=""
    BEGIN_COUNT=0
    END_COUNT=0
fi

assert_equal 12 "$BEGIN_COUNT"
assert_equal 12 "$END_COUNT"

# --------------------------------------------------
# Verify numbering across the digit boundary
# --------------------------------------------------

assert_contains 'MARKDOWNMERGER - BEGIN FILE 000001' "$CONTENT"
assert_contains 'MARKDOWNMERGER - BEGIN FILE 000009' "$CONTENT"
assert_contains 'MARKDOWNMERGER - BEGIN FILE 000010' "$CONTENT"
assert_contains 'MARKDOWNMERGER - BEGIN FILE 000012' "$CONTENT"

assert_contains 'MARKDOWNMERGER - END FILE 000001' "$CONTENT"
assert_contains 'MARKDOWNMERGER - END FILE 000010' "$CONTENT"
assert_contains 'MARKDOWNMERGER - END FILE 000012' "$CONTENT"

assert_not_contains 'MARKDOWNMERGER - BEGIN FILE 000000' "$CONTENT"
assert_not_contains 'MARKDOWNMERGER - BEGIN FILE 000013' "$CONTENT"

# --------------------------------------------------
# Verify file content and deterministic ordering
# --------------------------------------------------

assert_contains 'FILE_01_MARKER' "$CONTENT"
assert_contains 'FILE_10_MARKER' "$CONTENT"
assert_contains 'FILE_12_MARKER' "$CONTENT"

FIRST_LINE="$(grep -nF 'SOURCE: {"path":"file-01.md"}' "$DOCUMENT" | cut -d: -f1)"
NINTH_LINE="$(grep -nF 'SOURCE: {"path":"file-09.md"}' "$DOCUMENT" | cut -d: -f1)"
TENTH_LINE="$(grep -nF 'SOURCE: {"path":"file-10.md"}' "$DOCUMENT" | cut -d: -f1)"
LAST_LINE="$(grep -nF 'SOURCE: {"path":"file-12.md"}' "$DOCUMENT" | cut -d: -f1)"

if (( FIRST_LINE < NINTH_LINE &&
      NINTH_LINE < TENTH_LINE &&
      TENTH_LINE < LAST_LINE )); then
    ORDER_STATUS=1
else
    ORDER_STATUS=0
fi

assert_equal 1 "$ORDER_STATUS"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
