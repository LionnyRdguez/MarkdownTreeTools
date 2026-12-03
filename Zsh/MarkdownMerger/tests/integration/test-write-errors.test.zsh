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

REAL_MV="$(command -v mv)"

# --------------------------------------------------
# Mock mv: simulate failure during final document commit
# --------------------------------------------------

cat > "$MOCK_BIN/mv" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "-nT" ]; then
        : > "$MM_TEST_MV_MARKER"
        printf 'mv: simulated final output commit failure\n' >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_MV" "$@"
MOCK

chmod +x "$MOCK_BIN/mv"

# --------------------------------------------------
# Source fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/fatal-write"
OUTPUT_DIR="$SOURCE_DIR/fatal-write Markdown Merged"
DOCUMENT="$OUTPUT_DIR/fatal-writeMarkdownContextTree.md"
MV_MARKER="$WORK_DIR/mv-failure-called"
LOG="$WORK_DIR/write-error.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# First document' 'FIRST_SOURCE_MARKER' \
    > "$SOURCE_DIR/first.md"

printf '%s\n' '# Second document' 'SECOND_SOURCE_MARKER' \
    > "$SOURCE_DIR/second.md"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_MV_MARKER="$MV_MARKER" \
    MM_TEST_REAL_MV="$REAL_MV" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

# --------------------------------------------------
# A write/commit failure must remain fatal
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$MV_MARKER"

# --------------------------------------------------
# No incomplete final document may remain
# --------------------------------------------------

assert_file_not_exists "$DOCUMENT"
assert_directory_not_exists "$OUTPUT_DIR"

# --------------------------------------------------
# Original source files must remain untouched
# --------------------------------------------------

assert_file_exists "$SOURCE_DIR/first.md"
assert_file_exists "$SOURCE_DIR/second.md"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
