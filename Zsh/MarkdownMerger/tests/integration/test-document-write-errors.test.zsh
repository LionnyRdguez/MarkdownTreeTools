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

REAL_CAT="$(command -v cat)"

# --------------------------------------------------
# Mock cat: fail only when MarkdownMerger appends
# the combined body to the final temporary document.
# --------------------------------------------------

cat > "$MOCK_BIN/cat" <<'MOCK'
#!/bin/sh

for argument do
    case "$argument" in
        */combined-body)
            : > "$MM_TEST_CAT_MARKER"
            printf 'cat: simulated combined body write failure\n' >&2
            exit 1
            ;;
    esac
done

exec "$MM_TEST_REAL_CAT" "$@"
MOCK

chmod +x "$MOCK_BIN/cat"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/document-write-failure"
OUTPUT_DIR="$SOURCE_DIR/document-write-failure Markdown Merged"
DOCUMENT="$OUTPUT_DIR/document-write-failureMarkdownContextTree.md"

SOURCE_FILE="$SOURCE_DIR/input.md"
CAT_MARKER="$WORK_DIR/document-write-failure-called"
LOG="$WORK_DIR/document-write-error.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Source document' 'DOCUMENT_WRITE_SOURCE_MARKER' \
    > "$SOURCE_FILE"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_REAL_CAT="$REAL_CAT" \
    MM_TEST_CAT_MARKER="$CAT_MARKER" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"


# --------------------------------------------------
# A final document write failure must remain fatal
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$CAT_MARKER"
assert_contains 'could not write the combined Markdown document' "$LOG_CONTENT"

# --------------------------------------------------
# Cleanup must remove the incomplete output
# --------------------------------------------------

assert_directory_not_exists "$OUTPUT_DIR"
assert_file_not_exists "$DOCUMENT"

# --------------------------------------------------
# Original source remains untouched
# --------------------------------------------------

assert_file_exists "$SOURCE_FILE"
assert_contains 'DOCUMENT_WRITE_SOURCE_MARKER' "$(cat "$SOURCE_FILE")"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
