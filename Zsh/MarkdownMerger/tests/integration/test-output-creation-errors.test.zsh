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

REAL_MKDIR="$(command -v mkdir)"

# --------------------------------------------------
# Mock mkdir: fail only for the requested output path
# --------------------------------------------------

cat > "$MOCK_BIN/mkdir" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_FAIL_MKDIR_PATH" ]; then
        : > "$MM_TEST_MKDIR_MARKER"
        printf 'mkdir: simulated output directory creation failure\n' >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_MKDIR" "$@"
MOCK

chmod +x "$MOCK_BIN/mkdir"

# --------------------------------------------------
# Source fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/mkdir-failure"
SOURCE_FILE="$SOURCE_DIR/input.md"
OUTPUT_DIR="$SOURCE_DIR/mkdir-failure Markdown Merged"
DOCUMENT="$OUTPUT_DIR/mkdir-failureMarkdownContextTree.md"

MKDIR_MARKER="$WORK_DIR/mkdir-failure-called"
LOG="$WORK_DIR/mkdir-error.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Source document' 'SOURCE_CONTENT_MARKER' \
    > "$SOURCE_FILE"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_FAIL_MKDIR_PATH="$OUTPUT_DIR" \
    MM_TEST_MKDIR_MARKER="$MKDIR_MARKER" \
    MM_TEST_REAL_MKDIR="$REAL_MKDIR" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

# --------------------------------------------------
# Output creation failure must remain fatal
# --------------------------------------------------

assert_equal 2 "$EXIT_CODE"
assert_contains 'could not create the output directory' "$(cat "$LOG")"
assert_file_exists "$MKDIR_MARKER"

# --------------------------------------------------
# No output directory or document may remain
# --------------------------------------------------

assert_directory_not_exists "$OUTPUT_DIR"
assert_file_not_exists "$DOCUMENT"

# --------------------------------------------------
# Original source must remain untouched
# --------------------------------------------------

assert_file_exists "$SOURCE_FILE"
SOURCE_CONTENT="$(cat "$SOURCE_FILE")"
assert_contains 'SOURCE_CONTENT_MARKER' "$SOURCE_CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
