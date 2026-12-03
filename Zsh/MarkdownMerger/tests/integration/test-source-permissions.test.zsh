#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"

READ_SOURCE="$WORK_DIR/unreadable-source"
SEARCH_SOURCE="$WORK_DIR/unsearchable-source"

trap 'chmod 700 "$READ_SOURCE" "$SEARCH_SOURCE" 2>/dev/null; rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Scenario 1: source directory is searchable but
# not readable.
# Expected: explicit source permission validation.
# --------------------------------------------------

READ_OUTPUT="$READ_SOURCE/unreadable-source Markdown Merged"
READ_LOG="$WORK_DIR/unreadable-source.log"

mkdir -p "$READ_SOURCE"

printf '%s\n' '# Source document' 'UNREADABLE_SOURCE_MARKER' \
    > "$READ_SOURCE/input.md"

chmod 300 "$READ_SOURCE"

if [[ ! -r "$READ_SOURCE" && -x "$READ_SOURCE" ]]; then
    if zsh -f "$SCRIPT_PATH" "$READ_SOURCE" > "$READ_LOG" 2>&1; then
        READ_EXIT_CODE=0
    else
        READ_EXIT_CODE=$?
    fi

    READ_LOG_CONTENT="$(cat "$READ_LOG")"

    assert_equal 2 "$READ_EXIT_CODE"
    assert_contains 'source directory is not readable or searchable' "$READ_LOG_CONTENT"
    assert_path_not_exists "$READ_OUTPUT"
else
    print '[SKIP] Cannot isolate missing read permission in this environment.'
fi

chmod 700 "$READ_SOURCE"

# --------------------------------------------------
# Scenario 2: source directory is readable but
# not searchable.
# Expected: directory access validation fails at cd.
# --------------------------------------------------

SEARCH_OUTPUT="$SEARCH_SOURCE/unsearchable-source Markdown Merged"
SEARCH_LOG="$WORK_DIR/unsearchable-source.log"

mkdir -p "$SEARCH_SOURCE"

printf '%s\n' '# Source document' 'UNSEARCHABLE_SOURCE_MARKER' \
    > "$SEARCH_SOURCE/input.md"

chmod 400 "$SEARCH_SOURCE"

if [[ -r "$SEARCH_SOURCE" && ! -x "$SEARCH_SOURCE" ]]; then
    if zsh -f "$SCRIPT_PATH" "$SEARCH_SOURCE" > "$SEARCH_LOG" 2>&1; then
        SEARCH_EXIT_CODE=0
    else
        SEARCH_EXIT_CODE=$?
    fi

    SEARCH_LOG_CONTENT="$(cat "$SEARCH_LOG")"

    assert_equal 2 "$SEARCH_EXIT_CODE"
    assert_contains 'could not access the source directory' "$SEARCH_LOG_CONTENT"
    assert_path_not_exists "$SEARCH_OUTPUT"
else
    print '[SKIP] Cannot isolate missing search permission in this environment.'
fi

chmod 700 "$SEARCH_SOURCE"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
