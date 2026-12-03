#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Fixture with special filenames
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/special-filenames"
OUTPUT_DIR="$SOURCE_DIR/special-filenames Markdown Merged"
DOCUMENT="$OUTPUT_DIR/special-filenamesMarkdownContextTree.md"

NEWLINE_NAME=$'line\nbreak.md'
TAB_NAME=$'tab\tname.md'
UNICODE_NAME='café-文档.md'

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Newline filename' 'NEWLINE_FILENAME_MARKER' \
    > "$SOURCE_DIR/$NEWLINE_NAME"

printf '%s\n' '# Tab filename' 'TAB_FILENAME_MARKER' \
    > "$SOURCE_DIR/$TAB_NAME"

printf '%s\n' '# Unicode filename' 'UNICODE_FILENAME_MARKER' \
    > "$SOURCE_DIR/$UNICODE_NAME"

# --------------------------------------------------
# Execute recursively
# --------------------------------------------------

LOG="$WORK_DIR/special-filenames.log"

if zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

assert_equal 0 "$EXIT_CODE"
assert_directory_exists "$OUTPUT_DIR"
assert_file_exists "$DOCUMENT"

# --------------------------------------------------
# Verify collected content
# --------------------------------------------------

if [[ -f "$DOCUMENT" ]]; then
    CONTENT="$(cat "$DOCUMENT")"
    FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DOCUMENT")"
else
    CONTENT=""
    FILE_COUNT=0
fi

assert_equal 3 "$FILE_COUNT"
assert_contains 'NEWLINE_FILENAME_MARKER' "$CONTENT"
assert_contains 'TAB_FILENAME_MARKER' "$CONTENT"
assert_contains 'UNICODE_FILENAME_MARKER' "$CONTENT"

# --------------------------------------------------
# Validate every SOURCE record as JSON
# --------------------------------------------------

python3 - "$DOCUMENT" "$NEWLINE_NAME" "$TAB_NAME" "$UNICODE_NAME" <<'PY'
import json
import sys
from pathlib import Path

document = Path(sys.argv[1])
expected_paths = set(sys.argv[2:])

content = document.read_text(encoding="utf-8")
actual_paths = []

for line in content.splitlines():
    if line.startswith("SOURCE: "):
        record = json.loads(line[len("SOURCE: "):])
        actual_paths.append(record["path"])

if len(actual_paths) != len(expected_paths):
    raise SystemExit(
        f"Expected {len(expected_paths)} source records, "
        f"found {len(actual_paths)}."
    )

if set(actual_paths) != expected_paths:
    raise SystemExit(
        f"Source paths differ.\n"
        f"Expected: {expected_paths!r}\n"
        f"Actual:   {set(actual_paths)!r}"
    )

print("[PASS] Every SOURCE record contains valid JSON.")
print("[PASS] Newlines and tabs were escaped and preserved.")
print("[PASS] Unicode filenames were preserved.")
PY

PARSE_STATUS=$?
assert_equal 0 "$PARSE_STATUS"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
