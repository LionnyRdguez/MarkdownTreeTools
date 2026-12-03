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
# Mock mkdir: simulate another process creating
# the output directory after the initial safety check.
# --------------------------------------------------

cat > "$MOCK_BIN/mkdir" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_RACE_MKDIR_PATH" ]; then
        "$MM_TEST_REAL_MKDIR" -- "$argument" || exit 1

        printf '%s\n' 'CONCURRENT_DIRECTORY_SENTINEL' \
            > "$argument/keep.txt" || exit 1

        : > "$MM_TEST_MKDIR_RACE_MARKER"
    fi
done

exec "$MM_TEST_REAL_MKDIR" "$@"
MOCK

chmod +x "$MOCK_BIN/mkdir"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/output-directory-race"
OUTPUT_DIR="$SOURCE_DIR/output-directory-race Markdown Merged"
DOCUMENT="$OUTPUT_DIR/output-directory-raceMarkdownContextTree.md"

SOURCE_FILE="$SOURCE_DIR/input.md"
RACE_MARKER="$WORK_DIR/mkdir-race-triggered"
LOG="$WORK_DIR/output-directory-race.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Original source' 'OUTPUT_DIRECTORY_RACE_SOURCE_MARKER' \
    > "$SOURCE_FILE"

# --------------------------------------------------
# Execute MarkdownMerger
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_REAL_MKDIR="$REAL_MKDIR" \
    MM_TEST_RACE_MKDIR_PATH="$OUTPUT_DIR" \
    MM_TEST_MKDIR_RACE_MARKER="$RACE_MARKER" \
    zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"

# --------------------------------------------------
# The concurrent creation must be detected
# --------------------------------------------------

assert_equal 2 "$EXIT_CODE"
assert_file_exists "$RACE_MARKER"
assert_contains 'could not create the output directory' "$LOG_CONTENT"

# --------------------------------------------------
# The directory and its original content must survive
# --------------------------------------------------

assert_directory_exists "$OUTPUT_DIR"
assert_file_exists "$OUTPUT_DIR/keep.txt"

SENTINEL_CONTENT="$(cat "$OUTPUT_DIR/keep.txt")"
assert_equal 'CONCURRENT_DIRECTORY_SENTINEL' "$SENTINEL_CONTENT"

# The merger must not publish its document there.
assert_file_not_exists "$DOCUMENT"

# --------------------------------------------------
# Original source remains untouched
# --------------------------------------------------

assert_file_exists "$SOURCE_FILE"
assert_contains 'OUTPUT_DIRECTORY_RACE_SOURCE_MARKER' \
    "$(cat "$SOURCE_FILE")"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
