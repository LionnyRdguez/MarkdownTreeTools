#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)" || exit 1
trap 'command rm -rf -- "$WORK_DIR"' EXIT

# --------------------------------------------------
# Fixture
# --------------------------------------------------

PARENT_SOURCE="$WORK_DIR/parent-source"

PROJECT_SOURCE="$PARENT_SOURCE/ProjectMarkdown"
MARKDOWN_SOURCE="$PARENT_SOURCE/Markdown"

PROJECT_OUTPUT="$PROJECT_SOURCE/ProjectMarkdown Merged"
MARKDOWN_OUTPUT="$MARKDOWN_SOURCE/Markdown Merged"

PROJECT_DOCUMENT="$PROJECT_OUTPUT/ProjectMarkdownContextTree.md"
MARKDOWN_DOCUMENT="$MARKDOWN_OUTPUT/MarkdownContextTree.md"

PARENT_OUTPUT="$PARENT_SOURCE/parent-source Markdown Merged"
PARENT_DOCUMENT="$PARENT_OUTPUT/parent-sourceMarkdownContextTree.md"

mkdir -p "$PROJECT_SOURCE" "$MARKDOWN_SOURCE" || exit 1

printf '%s\n' '# Project Markdown source' 'PROJECT_SOURCE_MARKER' \
    > "$PROJECT_SOURCE/project.md"

printf '%s\n' '# Markdown source' 'MARKDOWN_SOURCE_MARKER' \
    > "$MARKDOWN_SOURCE/markdown.md"

printf '%s\n' '# Parent source' 'PARENT_SOURCE_MARKER' \
    > "$PARENT_SOURCE/parent.md"

# --------------------------------------------------
# Generate previous output directories
# --------------------------------------------------

if zsh -f "$SCRIPT_PATH" --tree "$PROJECT_SOURCE" \
    > "$WORK_DIR/project.log" 2>&1; then
    PROJECT_EXIT_CODE=0
else
    PROJECT_EXIT_CODE=$?
fi

assert_equal 0 "$PROJECT_EXIT_CODE"
assert_directory_exists "$PROJECT_OUTPUT"
assert_file_exists "$PROJECT_DOCUMENT"

if zsh -f "$SCRIPT_PATH" --tree "$MARKDOWN_SOURCE" \
    > "$WORK_DIR/markdown.log" 2>&1; then
    MARKDOWN_EXIT_CODE=0
else
    MARKDOWN_EXIT_CODE=$?
fi

assert_equal 0 "$MARKDOWN_EXIT_CODE"
assert_directory_exists "$MARKDOWN_OUTPUT"
assert_file_exists "$MARKDOWN_DOCUMENT"

# --------------------------------------------------
# Collect the parent directory recursively
# --------------------------------------------------

if zsh -f "$SCRIPT_PATH" --tree "$PARENT_SOURCE" \
    > "$WORK_DIR/parent.log" 2>&1; then
    PARENT_EXIT_CODE=0
else
    PARENT_EXIT_CODE=$?
fi

assert_equal 0 "$PARENT_EXIT_CODE"
assert_directory_exists "$PARENT_OUTPUT"
assert_file_exists "$PARENT_DOCUMENT"

# --------------------------------------------------
# Verify previous output directories were pruned
# --------------------------------------------------

if [[ -f "$PARENT_DOCUMENT" ]]; then
    CONTENT="$(< "$PARENT_DOCUMENT")"

    PROJECT_MARKER_COUNT="$(grep -F -c 'PROJECT_SOURCE_MARKER' "$PARENT_DOCUMENT")"
    MARKDOWN_MARKER_COUNT="$(grep -F -c 'MARKDOWN_SOURCE_MARKER' "$PARENT_DOCUMENT")"
    PARENT_MARKER_COUNT="$(grep -F -c 'PARENT_SOURCE_MARKER' "$PARENT_DOCUMENT")"
else
    CONTENT=""
    PROJECT_MARKER_COUNT=0
    MARKDOWN_MARKER_COUNT=0
    PARENT_MARKER_COUNT=0
fi

# Exactly three original source files must be collected.
assert_contains 'Files included: 3' "$CONTENT"

# Each original marker must appear exactly once.
# A count of two would indicate that a previous merged document was collected.
assert_equal 1 "$PROJECT_MARKER_COUNT"
assert_equal 1 "$MARKDOWN_MARKER_COUNT"
assert_equal 1 "$PARENT_MARKER_COUNT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
