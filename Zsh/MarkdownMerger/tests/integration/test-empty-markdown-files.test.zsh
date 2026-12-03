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

SOURCE_DIR="$WORK_DIR/empty-markdown-files"
NESTED_DIR="$SOURCE_DIR/nested"

OUTPUT_DIR="$SOURCE_DIR/empty-markdown-files Markdown Merged"
DOCUMENT="$OUTPUT_DIR/empty-markdown-filesMarkdownContextTree.md"

mkdir -p "$NESTED_DIR"

# A completely empty Markdown file.
: > "$SOURCE_DIR/empty.md"

# A Markdown file containing only whitespace.
printf ' \t\n   \t\n' > "$NESTED_DIR/whitespace.markdown"

# --------------------------------------------------
# Execute recursively
# --------------------------------------------------

LOG="$WORK_DIR/empty-files.log"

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

assert_equal 2 "$BEGIN_COUNT"
assert_equal 2 "$END_COUNT"

# Both empty/whitespace-only files must be collected.
assert_contains 'SOURCE: {"path":"empty.md"}' "$CONTENT"
assert_contains 'SOURCE: {"path":"nested/whitespace.markdown"}' "$CONTENT"

# --------------------------------------------------
# Verify that the original files remain empty/whitespace-only
# and were not modified by the merger.
# --------------------------------------------------

assert_equal 0 "$(wc -c < "$SOURCE_DIR/empty.md" | tr -d ' ')"

python3 - "$NESTED_DIR/whitespace.markdown" <<'PY'
import sys
from pathlib import Path

content = Path(sys.argv[1]).read_bytes()

if content != b" \t\n   \t\n":
    raise SystemExit("Whitespace-only source file was modified.")

print("[PASS] Whitespace-only source content remains unchanged.")
PY

WHITESPACE_STATUS=$?
assert_equal 0 "$WHITESPACE_STATUS"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
