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
# Mock cat: fail only for one selected source file
# --------------------------------------------------

cat > "$MOCK_BIN/cat" <<'MOCK'
#!/bin/sh

for argument do
    if [ "$argument" = "$MM_TEST_FAIL_CAT_PATH" ]; then
        : > "$MM_TEST_CAT_MARKER"
        printf 'cat: %s: simulated read failure\n' "$argument" >&2
        exit 1
    fi
done

exec "$MM_TEST_REAL_CAT" "$@"
MOCK

chmod +x "$MOCK_BIN/cat"

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_with_mock_cat() {
    local log_file="$1"
    local fail_path="$2"
    local marker_file="$3"
    shift 3

    if PATH="$MOCK_BIN:$PATH" \
        MM_TEST_FAIL_CAT_PATH="$fail_path" \
        MM_TEST_CAT_MARKER="$marker_file" \
        MM_TEST_REAL_CAT="$REAL_CAT" \
        zsh -f "$SCRIPT_PATH" "$@" > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# Strict mode: a read failure aborts processing
# --------------------------------------------------

STRICT_SOURCE="$WORK_DIR/strict-read"
STRICT_BAD_FILE="$STRICT_SOURCE/a-unreadable.md"
STRICT_OUTPUT_DIR="$STRICT_SOURCE/strict-read Markdown Merged"
STRICT_MARKER="$WORK_DIR/strict-cat-called"

mkdir -p "$STRICT_SOURCE"

printf '%s\n' '# Unreadable document' 'STRICT_UNREADABLE_MARKER' \
    > "$STRICT_BAD_FILE"

printf '%s\n' '# Available document' 'STRICT_AVAILABLE_MARKER' \
    > "$STRICT_SOURCE/z-readable.md"

run_with_mock_cat \
    "$WORK_DIR/strict-read.log" \
    "$STRICT_BAD_FILE" \
    "$STRICT_MARKER" \
    --tree "$STRICT_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$STRICT_MARKER"
assert_directory_not_exists "$STRICT_OUTPUT_DIR"

# --------------------------------------------------
# Continue mode: skip unreadable file and preserve
# the remaining readable documents
# --------------------------------------------------

CONTINUE_SOURCE="$WORK_DIR/continue-read"
CONTINUE_BAD_FILE="$CONTINUE_SOURCE/a-unreadable.md"
CONTINUE_OUTPUT_DIR="$CONTINUE_SOURCE/continue-read Markdown Merged"
CONTINUE_DOCUMENT="$CONTINUE_OUTPUT_DIR/continue-readMarkdownContextTree.md"
CONTINUE_MARKER="$WORK_DIR/continue-cat-called"

mkdir -p "$CONTINUE_SOURCE"

printf '%s\n' '# Unreadable document' 'CONTINUE_UNREADABLE_MARKER' \
    > "$CONTINUE_BAD_FILE"

printf '%s\n' '# Available document' 'CONTINUE_AVAILABLE_MARKER' \
    > "$CONTINUE_SOURCE/z-readable.md"

run_with_mock_cat \
    "$WORK_DIR/continue-read.log" \
    "$CONTINUE_BAD_FILE" \
    "$CONTINUE_MARKER" \
    --continue --tree "$CONTINUE_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$CONTINUE_MARKER"
assert_directory_exists "$CONTINUE_OUTPUT_DIR"
assert_file_exists "$CONTINUE_DOCUMENT"

if [[ -f "$CONTINUE_DOCUMENT" ]]; then
    CONTINUE_CONTENT="$(cat "$CONTINUE_DOCUMENT")"
else
    CONTINUE_CONTENT=""
fi

assert_contains 'CONTINUE_AVAILABLE_MARKER' "$CONTINUE_CONTENT"
assert_not_contains 'CONTINUE_UNREADABLE_MARKER' "$CONTINUE_CONTENT"
assert_contains 'PARTIAL' "$CONTINUE_CONTENT"

# Warning record
assert_contains 'jsonl' "$CONTINUE_CONTENT"
assert_contains '"path"' "$CONTINUE_CONTENT"
assert_contains '"type"' "$CONTINUE_CONTENT"
assert_contains '"message"' "$CONTINUE_CONTENT"
assert_contains 'a-unreadable.md' "$CONTINUE_CONTENT"

# --------------------------------------------------
# Continue mode with no readable files:
# do not create an empty output document
# --------------------------------------------------

EMPTY_SOURCE="$WORK_DIR/no-readable-files"
EMPTY_BAD_FILE="$EMPTY_SOURCE/only-unreadable.md"
EMPTY_OUTPUT_DIR="$EMPTY_SOURCE/no-readable-files Markdown Merged"
EMPTY_DOCUMENT="$EMPTY_OUTPUT_DIR/no-readable-filesMarkdownContextTree.md"
EMPTY_MARKER="$WORK_DIR/empty-cat-called"

mkdir -p "$EMPTY_SOURCE"

printf '%s\n' '# Unreadable document' 'ONLY_UNREADABLE_MARKER' \
    > "$EMPTY_BAD_FILE"

run_with_mock_cat \
    "$WORK_DIR/no-readable-files.log" \
    "$EMPTY_BAD_FILE" \
    "$EMPTY_MARKER" \
    --continue --tree "$EMPTY_SOURCE"

assert_equal 1 "$RUN_EXIT_CODE"
assert_file_exists "$EMPTY_MARKER"
assert_directory_not_exists "$EMPTY_OUTPUT_DIR"
assert_file_not_exists "$EMPTY_DOCUMENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
