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
# Mock find: fail only for one selected directory
# --------------------------------------------------

cat > "$MOCK_BIN/find" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_FAIL_FIND_PATH" ]; then
        printf 'find: %s: simulated permission denied\n' "$argument" >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_FIND" "$@"
MOCK

chmod +x "$MOCK_BIN/find"

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_with_mock_find() {
    local log_file="$1"
    local fail_path="$2"
    shift 2

    if PATH="$MOCK_BIN:$PATH" \
        MM_TEST_FAIL_FIND_PATH="$fail_path" \
        MM_TEST_REAL_FIND="$REAL_FIND" \
        zsh -f "$SCRIPT_PATH" "$@" > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# Strict mode: a traversal error aborts processing
# --------------------------------------------------

STRICT_SOURCE="$WORK_DIR/strict-recovery"
STRICT_BLOCKED_DIR="$STRICT_SOURCE/blocked-dir"
STRICT_OUTPUT_DIR="$STRICT_SOURCE/strict-recovery Markdown Merged"

mkdir -p "$STRICT_BLOCKED_DIR"

printf '%s\n' '# Root document' 'STRICT_ROOT_MARKER' \
    > "$STRICT_SOURCE/root.md"

printf '%s\n' '# Blocked document' 'STRICT_BLOCKED_MARKER' \
    > "$STRICT_BLOCKED_DIR/blocked.md"

STRICT_LOG="$WORK_DIR/strict.log"

run_with_mock_find \
    "$STRICT_LOG" \
    "$STRICT_BLOCKED_DIR" \
    --tree "$STRICT_SOURCE"

STRICT_LOG_CONTENT="$(cat "$STRICT_LOG")"

assert_equal 1 "$RUN_EXIT_CODE"
assert_directory_not_exists "$STRICT_OUTPUT_DIR"
assert_contains 'could not enumerate directory blocked-dir' "$STRICT_LOG_CONTENT"

# --------------------------------------------------
# Continue mode: skip the affected directory
# and produce a partial document from usable files
# --------------------------------------------------

CONTINUE_SOURCE="$WORK_DIR/continue-recovery"
CONTINUE_BLOCKED_DIR="$CONTINUE_SOURCE/blocked-dir"
CONTINUE_OUTPUT_DIR="$CONTINUE_SOURCE/continue-recovery Markdown Merged"
CONTINUE_DOCUMENT="$CONTINUE_OUTPUT_DIR/continue-recoveryMarkdownContextTree.md"

mkdir -p "$CONTINUE_BLOCKED_DIR"

printf '%s\n' '# Available document' 'CONTINUE_ROOT_MARKER' \
    > "$CONTINUE_SOURCE/root.md"

printf '%s\n' '# Unavailable document' 'CONTINUE_BLOCKED_MARKER' \
    > "$CONTINUE_BLOCKED_DIR/blocked.md"

CONTINUE_LOG="$WORK_DIR/continue.log"

run_with_mock_find \
    "$CONTINUE_LOG" \
    "$CONTINUE_BLOCKED_DIR" \
    --continue --tree "$CONTINUE_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_directory_exists "$CONTINUE_OUTPUT_DIR"
assert_file_exists "$CONTINUE_DOCUMENT"

if [[ -f "$CONTINUE_DOCUMENT" ]]; then
    CONTINUE_CONTENT="$(cat "$CONTINUE_DOCUMENT")"
else
    CONTINUE_CONTENT=""
fi

# --------------------------------------------------
# Partial document content
# --------------------------------------------------

assert_contains 'CONTINUE_ROOT_MARKER' "$CONTINUE_CONTENT"
assert_not_contains 'CONTINUE_BLOCKED_MARKER' "$CONTINUE_CONTENT"
assert_contains 'PARTIAL' "$CONTINUE_CONTENT"

# --------------------------------------------------
# Warning report
# --------------------------------------------------

assert_contains 'jsonl' "$CONTINUE_CONTENT"
assert_contains '"path"' "$CONTINUE_CONTENT"
assert_contains '"type"' "$CONTINUE_CONTENT"
assert_contains '"message"' "$CONTINUE_CONTENT"
assert_contains 'blocked-dir' "$CONTINUE_CONTENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
