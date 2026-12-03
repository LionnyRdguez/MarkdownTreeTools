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

REAL_RM="$(command -v rm)"

# --------------------------------------------------
# Mock rm: fail only on the first attempt to remove
# MarkdownMerger's temporary workspace.
# --------------------------------------------------

cat > "$MOCK_BIN/rm" <<'MOCK'
#!/bin/sh

TARGET=""
EXPECT_TARGET=0

for argument do
    if [ "$EXPECT_TARGET" -eq 1 ]; then
        TARGET="$argument"
        break
    fi

    if [ "$argument" = "--" ]; then
        EXPECT_TARGET=1
    fi
done

case "$TARGET" in
    */.markdown-merger.*)
        if [ ! -e "$MM_TEST_RM_FAILURE_MARKER" ]; then
            : > "$MM_TEST_RM_FAILURE_MARKER"
            printf '%s\n' "$TARGET" > "$MM_TEST_RM_TARGET_FILE"
            printf 'rm: simulated temporary workspace cleanup failure\n' >&2
            exit 1
        fi
        ;;
esac

exec "$MM_TEST_REAL_RM" "$@"
MOCK

chmod +x "$MOCK_BIN/rm"

# --------------------------------------------------
# Fixture
# --------------------------------------------------

SOURCE_DIR="$WORK_DIR/cleanup-recovery"
OUTPUT_DIR="$SOURCE_DIR/cleanup-recovery Markdown Merged"
DOCUMENT="$OUTPUT_DIR/cleanup-recoveryMarkdownContextTree.md"

SOURCE_FILE="$SOURCE_DIR/input.md"

RM_MARKER="$WORK_DIR/rm-failure-called"
RM_TARGET_FILE="$WORK_DIR/failed-cleanup-target"
LOG="$WORK_DIR/cleanup-recovery.log"

mkdir -p "$SOURCE_DIR"

printf '%s\n' '# Cleanup recovery document' 'CLEANUP_RECOVERY_SOURCE_MARKER' \
    > "$SOURCE_FILE"

# --------------------------------------------------
# Execute MarkdownMerger
# --------------------------------------------------

if PATH="$MOCK_BIN:$PATH" \
    MM_TEST_REAL_RM="$REAL_RM" \
    MM_TEST_RM_FAILURE_MARKER="$RM_MARKER" \
    MM_TEST_RM_TARGET_FILE="$RM_TARGET_FILE" \
    zsh -f "$SCRIPT_PATH" --tree "$SOURCE_DIR" \
    > "$LOG" 2>&1; then
    EXIT_CODE=0
else
    EXIT_CODE=$?
fi

LOG_CONTENT="$(cat "$LOG")"

# --------------------------------------------------
# The initial cleanup failure must be reported
# --------------------------------------------------

assert_equal 1 "$EXIT_CODE"
assert_file_exists "$RM_MARKER"
assert_file_exists "$RM_TARGET_FILE"

assert_contains 'could not remove temporary working directory' "$LOG_CONTENT"
assert_contains 'Temporary cleanup errors: 1' "$LOG_CONTENT"
assert_contains 'Exit code: 1' "$LOG_CONTENT"

# --------------------------------------------------
# The final document must remain valid and complete
# --------------------------------------------------

assert_file_exists "$DOCUMENT"

DOCUMENT_CONTENT="$(cat "$DOCUMENT")"

assert_contains 'CLEANUP_RECOVERY_SOURCE_MARKER' "$DOCUMENT_CONTENT"
assert_contains 'Collection status: COMPLETE' "$DOCUMENT_CONTENT"

# --------------------------------------------------
# EXIT cleanup must successfully retry removing
# the temporary workspace.
# --------------------------------------------------

RECORDED_WORK_DIR="$(cat "$RM_TARGET_FILE")"

assert_path_not_exists "$RECORDED_WORK_DIR"

# Original source remains untouched.
assert_file_exists "$SOURCE_FILE"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
