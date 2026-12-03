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
# Mock find: fail when enumerating the blocked directory
# --------------------------------------------------

cat > "$MOCK_BIN/find" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_FAIL_FIND_PATH" ]; then
        : > "$MM_TEST_FIND_MARKER"
        printf 'find: simulated traversal failure\n' >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_FIND" "$@"
MOCK

chmod +x "$MOCK_BIN/find"

# --------------------------------------------------
# Fixture: all Markdown files are inside the blocked dir
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/no-usable-files"
BLOCKED_DIR="$SOURCE_DIR/blocked-dir"

OUTPUT_DIR="$SOURCE_DIR/no-usable-files Markdown Merged"
DOCUMENT="$OUTPUT_DIR/no-usable-filesMarkdownContextTree.md"

FIND_MARKER="$WORK_DIR/find-failure-called"
LOG="$WORK_DIR/no-usable-files.log"

mkdir -p "$BLOCKED_DIR"

printf '%s\n' '# Unavailable document' 'UNAVAILABLE_ONLY_MARKER' \
    > "$BLOCKED_DIR/unavailable.md"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_FAIL_FIND_PATH="$BLOCKED_DIR" \
    MM_TEST_FIND_MARKER="$FIND_MARKER" \
    MM_TEST_REAL_FIND="$REAL_FIND" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"

# --------------------------------------------------
# The traversal error must be detected
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$FIND_MARKER"
assert_contains 'Warning: skipped directory: blocked-dir' "$LOG_CONTENT"
assert_contains 'Collection could not be generated: no Markdown files were collected' "$LOG_CONTENT"
assert_contains 'Directories skipped: 1' "$LOG_CONTENT"
assert_contains 'Collection status: PARTIAL' "$LOG_CONTENT"

# --------------------------------------------------
# No usable files: no output may be created
# --------------------------------------------------

assert_directory_not_exists "$OUTPUT_DIR"
assert_file_not_exists "$DOCUMENT"

# --------------------------------------------------
# The original Markdown file must remain untouched
# --------------------------------------------------

assert_file_exists "$BLOCKED_DIR/unavailable.md"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
