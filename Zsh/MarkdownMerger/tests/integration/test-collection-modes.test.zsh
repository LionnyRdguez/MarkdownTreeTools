#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

EXTERNAL_TARGET="$WORK_DIR/external-only.md"
printf '%s\n' '# External file' 'EXTERNAL_ONLY_MARKER' > "$EXTERNAL_TARGET"

# --------------------------------------------------
# Fixture creation
# --------------------------------------------------

create_fixture() {
    local source_dir="$1"

    mkdir -p "$source_dir" || return 1

    command cp -R "$TEST_DIR/fixtures/collection-basic/." "$source_dir/" ||
        return 1

    ln -s "$EXTERNAL_TARGET" "$source_dir/linked.md" || return 1
}

# --------------------------------------------------
# Default collection mode
# --------------------------------------------------

DEFAULT_SOURCE="$WORK_DIR/collection-default"
create_fixture "$DEFAULT_SOURCE"

DEFAULT_LOG="$WORK_DIR/default.log"
DEFAULT_OUTPUT_DIR="$DEFAULT_SOURCE/collection-default Markdown Merged"
DEFAULT_DOCUMENT="$DEFAULT_OUTPUT_DIR/collection-defaultMarkdownContext.md"

if zsh -f "$SCRIPT_PATH" "$DEFAULT_SOURCE" > "$DEFAULT_LOG" 2>&1; then
    DEFAULT_EXIT_CODE=0
else
    DEFAULT_EXIT_CODE=$?
fi

assert_equal 0 "$DEFAULT_EXIT_CODE"
assert_directory_exists "$DEFAULT_OUTPUT_DIR"
assert_file_exists "$DEFAULT_DOCUMENT"

if [[ -f "$DEFAULT_DOCUMENT" ]]; then
    DEFAULT_CONTENT="$(< "$DEFAULT_DOCUMENT")"
    DEFAULT_FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$DEFAULT_DOCUMENT")"
else
    DEFAULT_CONTENT=""
    DEFAULT_FILE_COUNT=0
fi

assert_equal 2 "$DEFAULT_FILE_COUNT"

assert_contains "ROOT_ALPHA_MARKER" $DEFAULT_CONTENT
assert_contains "ROOT_BETA_MARKER" $DEFAULT_CONTENT
assert_not_contains "CHILD_MARKER" $DEFAULT_CONTENT
assert_not_contains "DEEP_MARKER" $DEFAULT_CONTENT
assert_not_contains "HIDDEN_FILE_MARKER" $DEFAULT_CONTENT
assert_not_contains "HIDDEN_DIR_MARKER" $DEFAULT_CONTENT
assert_not_contains "EXTERNAL_ONLY_MARKER" $DEFAULT_CONTENT
assert_not_contains "This is not Markdown." $DEFAULT_CONTENT

# --------------------------------------------------
# Recursive collection mode
# --------------------------------------------------

TREE_SOURCE="$WORK_DIR/collection-tree"
create_fixture "$TREE_SOURCE"

TREE_LOG="$WORK_DIR/tree.log"
TREE_OUTPUT_DIR="$TREE_SOURCE/collection-tree Markdown Merged"
TREE_DOCUMENT="$TREE_OUTPUT_DIR/collection-treeMarkdownContextTree.md"

if zsh -f "$SCRIPT_PATH" --tree "$TREE_SOURCE" > "$TREE_LOG" 2>&1; then
    TREE_EXIT_CODE=0
else
    TREE_EXIT_CODE=$?
fi

assert_equal 0 "$TREE_EXIT_CODE"
assert_directory_exists "$TREE_OUTPUT_DIR"
assert_file_exists "$TREE_DOCUMENT"

if [[ -f "$TREE_DOCUMENT" ]]; then
    TREE_CONTENT="$(< "$TREE_DOCUMENT")"
    TREE_FILE_COUNT="$(grep -c 'MARKDOWNMERGER - BEGIN FILE' "$TREE_DOCUMENT")"
else
    TREE_CONTENT=""
    TREE_FILE_COUNT=0
fi

assert_equal 4 "$TREE_FILE_COUNT"

assert_contains "ROOT_ALPHA_MARKER" $TREE_CONTENT
assert_contains "ROOT_BETA_MARKER" $TREE_CONTENT
assert_contains "CHILD_MARKER" $TREE_CONTENT
assert_contains "DEEP_MARKER" $TREE_CONTENT
assert_not_contains "HIDDEN_FILE_MARKER" $TREE_CONTENT
assert_not_contains "HIDDEN_DIR_MARKER" $TREE_CONTENT
assert_not_contains "EXTERNAL_ONLY_MARKER" $TREE_CONTENT
assert_not_contains "This is not Markdown." $TREE_CONTENT

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
