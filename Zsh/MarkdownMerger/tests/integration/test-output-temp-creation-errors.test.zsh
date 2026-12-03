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

REAL_MKTEMP="$(command -v mktemp)"

# --------------------------------------------------
# Mock mktemp: fail only when creating the final
# temporary document inside the output directory.
# --------------------------------------------------

cat > "$MOCK_BIN/mktemp" <<'MOCK'
#!/bin/sh

for argument do
    case "$argument" in
        */.markdown-merger-output.XXXXXXXX)
            : > "$MM_TEST_MKTEMP_MARKER"
            printf 'mktemp: simulated output temporary file creation failure\n' >&2
            exit 1
            ;;
    esac
done

exec "$MM_TEST_REAL_MKTEMP" "$@"
MOCK

chmod +x "$MOCK_BIN/mktemp"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/output-temp-failure"
OUTPUT_DIR="$SOURCE_DIR/output-temp-failure Markdown Merged"
DOCUMENT="$OUTPUT_DIR/output-temp-failureMarkdownContextTree.md"

SOURCE_FILE="$SOURCE_DIR/input.md"
MKTEMP_MARKER="$WORK_DIR/output-temp-mktemp-called"
LOG="$WORK_DIR/output-temp-error.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Source document' 'OUTPUT_TEMP_SOURCE_MARKER' \
    > "$SOURCE_FILE"

# --------------------------------------------------
# Execute with --continue
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_REAL_MKTEMP="$REAL_MKTEMP" \
    MM_TEST_MKTEMP_MARKER="$MKTEMP_MARKER" \
    zsh -f "$SCRIPT_PATH" --continue --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"

# --------------------------------------------------
# Temporary output creation failure remains fatal
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$MKTEMP_MARKER"
assert_contains 'could not create the temporary output document' "$LOG_CONTENT"

# --------------------------------------------------
# Cleanup must remove the uncommitted output directory
# --------------------------------------------------

assert_directory_not_exists "$OUTPUT_DIR"
assert_file_not_exists "$DOCUMENT"

# --------------------------------------------------
# Original source remains untouched
# --------------------------------------------------

assert_file_exists "$SOURCE_FILE"
assert_contains 'OUTPUT_TEMP_SOURCE_MARKER' "$(cat "$SOURCE_FILE")"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
