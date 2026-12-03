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
# Mock mv: simulate another process creating the
# destination immediately before final publication.
# --------------------------------------------------

cat > "$MOCK_BIN/mv" <<'MOCK'
#!/bin/sh

if [ "$1" = "-nT" ] && [ "$2" = "--" ]; then
    SOURCE_TEMP="$3"
    DESTINATION="$4"

    printf '%s\n' 'PRESERVE_CONCURRENT_DESTINATION' > "$DESTINATION" || exit 1
    : > "$MM_TEST_RACE_MARKER"

    exec "$MM_TEST_REAL_MV" -nT -- "$SOURCE_TEMP" "$DESTINATION"
fi

exec "$MM_TEST_REAL_MV" "$@"
MOCK

chmod +x "$MOCK_BIN/mv"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/publication-race"
OUTPUT_DIR="$SOURCE_DIR/publication-race Markdown Merged"
DOCUMENT="$OUTPUT_DIR/publication-raceMarkdownContextTree.md"

RACE_MARKER="$WORK_DIR/publication-race-triggered"
LOG="$WORK_DIR/publication-race.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Original source' 'PUBLICATION_RACE_SOURCE_MARKER' \
    > "$SOURCE_DIR/input.md"

# --------------------------------------------------
# Execute MarkdownMerger
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_RACE_MARKER="$RACE_MARKER" \
    MM_TEST_REAL_MV="$REAL_MV" \
    zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"

# --------------------------------------------------
# The collision must be detected
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$RACE_MARKER"
assert_contains 'output file appeared during publication' "$LOG_CONTENT"

# --------------------------------------------------
# The concurrent destination must not be overwritten
# --------------------------------------------------

assert_file_exists "$DOCUMENT"

if [[ -f "$DOCUMENT" ]]; then
    DESTINATION_CONTENT="$(cat "$DOCUMENT")"
else
    DESTINATION_CONTENT=""
fi

assert_equal 'PRESERVE_CONCURRENT_DESTINATION' "$DESTINATION_CONTENT"
assert_not_contains 'PUBLICATION_RACE_SOURCE_MARKER' "$DESTINATION_CONTENT"

# --------------------------------------------------
# No temporary output document may remain
# --------------------------------------------------

REMAINING_TEMP_FILES="$(
    command find "$OUTPUT_DIR" -maxdepth 1 -type f \
        -name '.markdown-merger-output.*' -print
)"

assert_equal "" "$REMAINING_TEMP_FILES"

# The output directory remains because it contains
# the file created by the concurrent process.
assert_directory_exists "$OUTPUT_DIR"

# The original source remains untouched.
assert_file_exists "$SOURCE_DIR/input.md"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
