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

REAL_FIND="$(command -v find)"

# --------------------------------------------------
# Mock find: fail for a directory with special chars
# --------------------------------------------------

cat > "$MOCK_BIN/find" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_FAIL_FIND_PATH" ]; then
        printf 'find: simulated traversal failure\n' >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_FIND" "$@"
MOCK

chmod +x "$MOCK_BIN/find"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/warning-jsonl"
BLOCKED_NAME='blocked "quoted" \ branch'
BLOCKED_DIR="$SOURCE_DIR/$BLOCKED_NAME"

OUTPUT_DIR="$SOURCE_DIR/warning-jsonl Markdown Merged"
DOCUMENT="$OUTPUT_DIR/warning-jsonlMarkdownContextTree.md"

mkdir -p "$BLOCKED_DIR"

printf '%s\n' '# Available document' 'AVAILABLE_DOCUMENT_MARKER' \
    > "$SOURCE_DIR/available.md"

printf '%s\n' '# Blocked document' 'BLOCKED_DOCUMENT_MARKER' \
    > "$BLOCKED_DIR/blocked.md"

LOG="$WORK_DIR/warning-jsonl.log"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_FAIL_FIND_PATH="$BLOCKED_DIR" \
    MM_TEST_REAL_FIND="$REAL_FIND" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$DOCUMENT"

if [[ -f "$DOCUMENT" ]]; then
    CONTENT="$(cat "$DOCUMENT")"
else
    CONTENT=""
fi

assert_contains 'AVAILABLE_DOCUMENT_MARKER' "$CONTENT"
assert_not_contains 'BLOCKED_DOCUMENT_MARKER' "$CONTENT"
assert_contains 'PARTIAL' "$CONTENT"
assert_contains '```jsonl' "$CONTENT"

# --------------------------------------------------
# Parse the JSONL warning block and verify its record
# --------------------------------------------------

PARSE_STATUS=0

python3 - "$DOCUMENT" "$BLOCKED_NAME" <<'PY'
import json
import re
import sys
from pathlib import Path

document = Path(sys.argv[1])
expected_name = sys.argv[2]

content = document.read_text(encoding="utf-8")

match = re.search(
    r"```jsonl[ \t]*\r?\n(.*?)\r?\n```",
    content,
    re.DOTALL,
)

if not match:
    raise SystemExit("JSONL warning block not found.")

lines = [
    line for line in match.group(1).splitlines()
    if line.strip()
]

if not lines:
    raise SystemExit("JSONL warning block is empty.")

records = []

for line in lines:
    try:
        records.append(json.loads(line))
    except json.JSONDecodeError as error:
        raise SystemExit(f"Invalid JSONL record: {error}")

matching_records = [
    record for record in records
    if isinstance(record, dict)
    and record.get("path", "").split("/")[-1] == expected_name
]

if len(matching_records) != 1:
    raise SystemExit(
        f"Expected one warning for {expected_name!r}, "
        f"found {len(matching_records)}."
    )

record = matching_records[0]

for field in ("path", "type", "message"):
    if not isinstance(record.get(field), str) or not record[field]:
        raise SystemExit(f"Missing or invalid warning field: {field}")

print("[PASS] JSONL warning record is valid.")
print("[PASS] Special characters in the path were preserved.")
print("[PASS] Required warning fields are present.")
PY

PARSE_STATUS=$?

assert_equal 0 "$PARSE_STATUS"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
