#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Fixture creation
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/content-format"
mkdir -p "$SOURCE_DIR/nested"

printf '%s\n' '# First document' 'FIRST_CONTENT_MARKER' \
    > "$SOURCE_DIR/a-first.md"

# Deliberately create a file without a trailing newline.
printf '%s' 'SECOND_CONTENT_MARKER_WITHOUT_FINAL_NEWLINE' \
    > "$SOURCE_DIR/nested/b-second.markdown"

SPECIAL_NAME='special "quoted" \ name.md'

printf '%s\n' '# Special filename' 'SPECIAL_CONTENT_MARKER' \
    > "$SOURCE_DIR/$SPECIAL_NAME"

# --------------------------------------------------
# Execute MarkdownMerger
# --------------------------------------------------

LOG="$WORK_DIR/merger.log"

OUTPUT_DIR="$SOURCE_DIR/content-format Markdown Merged"
DOCUMENT="$OUTPUT_DIR/content-formatMarkdownContextTree.md"

if zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

assert_equal 0 "$EXIT_CODE"
assert_directory_exists "$OUTPUT_DIR"
assert_file_exists "$DOCUMENT"

if [[ -f "$DOCUMENT" ]]; then
    CONTENT="$(< "$DOCUMENT")"
    FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DOCUMENT")"
else
    CONTENT=""
    FILE_COUNT=0
fi

# --------------------------------------------------
# File numbering and markers
# --------------------------------------------------

assert_equal 3 "$FILE_COUNT"

assert_contains 'MARKDOWNMERGER - BEGIN FILE 000001' "$CONTENT"
assert_contains 'MARKDOWNMERGER - BEGIN FILE 000002' "$CONTENT"
assert_contains 'MARKDOWNMERGER - BEGIN FILE 000003' "$CONTENT"

assert_contains 'MARKDOWNMERGER - END FILE 000001' "$CONTENT"
assert_contains 'MARKDOWNMERGER - END FILE 000002' "$CONTENT"
assert_contains 'MARKDOWNMERGER - END FILE 000003' "$CONTENT"

# --------------------------------------------------
# Relative source paths and JSON escaping
# --------------------------------------------------

assert_contains 'SOURCE: {"path":"a-first.md"}' "$CONTENT"
assert_contains 'SOURCE: {"path":"nested/b-second.markdown"}' "$CONTENT"
assert_contains 'SOURCE: {"path":"special \"quoted\" \\ name.md"}' "$CONTENT"

# --------------------------------------------------
# Original content preservation
# --------------------------------------------------

assert_contains 'FIRST_CONTENT_MARKER' "$CONTENT"
assert_contains 'SECOND_CONTENT_MARKER_WITHOUT_FINAL_NEWLINE' "$CONTENT"
assert_contains 'SPECIAL_CONTENT_MARKER' "$CONTENT"

# --------------------------------------------------
# End markers must occupy independent lines
# --------------------------------------------------

assert_equal 1 "$(grep -Fxc 'MARKDOWNMERGER - END FILE 000001' "$DOCUMENT")"
assert_equal 1 "$(grep -Fxc 'MARKDOWNMERGER - END FILE 000002' "$DOCUMENT")"
assert_equal 1 "$(grep -Fxc 'MARKDOWNMERGER - END FILE 000003' "$DOCUMENT")"

# --------------------------------------------------
# Files must follow deterministic path ordering
# --------------------------------------------------

FIRST_LINE="$(grep -nF 'SOURCE: {"path":"a-first.md"}' "$DOCUMENT" | cut -d: -f1)"
SECOND_LINE="$(grep -nF 'SOURCE: {"path":"nested/b-second.markdown"}' "$DOCUMENT" | cut -d: -f1)"
SPECIAL_LINE="$(grep -nF 'SOURCE: {"path":"special \"quoted\" \\ name.md"}' "$DOCUMENT" | cut -d: -f1)"

if (( FIRST_LINE < SECOND_LINE && SECOND_LINE < SPECIAL_LINE )); then
    ORDER_STATUS=1
else
    ORDER_STATUS=0
fi

assert_equal 1 "$ORDER_STATUS"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
