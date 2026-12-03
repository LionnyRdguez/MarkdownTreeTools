#!/usr/bin/env zsh

# Integration tests for default and recursive processing modes.

emulate -LR zsh

# --------------------------------------------------
# Paths and test environment
# --------------------------------------------------

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"

source "$TEST_DIR/test-helpers.zsh"

SCRIPT_PATH="$PROJECT_ROOT/MarkitdownRecursive.zsh"

TEMP_DIR="$(mktemp -d)" || {
    print -u2 -- "Error: Could not create temporary test directory."
    exit 2
}

cleanup() {
    rm -rf -- "$TEMP_DIR"
}

trap cleanup EXIT

# --------------------------------------------------
# Mock MarkItDown dependency
# --------------------------------------------------

MOCK_BIN="$TEMP_DIR/bin"
MOCK_LOG="$TEMP_DIR/markitdown.log"

mkdir -p "$MOCK_BIN" || {
    print -u2 -- "Error: Could not create mock directory."
    exit 2
}

: > "$MOCK_LOG"
export MOCK_LOG

cat > "$MOCK_BIN/markitdown" <<'MOCK'
#!/usr/bin/env sh

# Validate the arguments received from the main script.
if [ "$#" -ne 3 ] || [ "$2" != "-o" ]; then
    printf 'Unexpected MarkItDown arguments.\n' >&2
    exit 64
fi

# Record every conversion.
printf 'conversion\n' >> "$MOCK_LOG" || exit 74

# Generate deterministic Markdown output.
printf 'Mock converted content\n' > "$3"
MOCK

chmod +x "$MOCK_BIN/markitdown" || {
    print -u2 -- "Error: Could not prepare mock executable."
    exit 2
}

export PATH="$MOCK_BIN:$PATH"

# --------------------------------------------------
# Test 1: Default mode processes only the source root
# --------------------------------------------------

DEFAULT_SOURCE_DIR="$TEMP_DIR/default source"
DEFAULT_OUTPUT_DIR="$DEFAULT_SOURCE_DIR/${DEFAULT_SOURCE_DIR:t} Markdown"

mkdir -p \
    "$DEFAULT_SOURCE_DIR/nested folder/deep folder" \
    "$DEFAULT_SOURCE_DIR/empty folder" || {
        print -u2 -- "Error: Could not prepare default source."
        exit 2
    }

printf 'Root document\n' > "$DEFAULT_SOURCE_DIR/root-note.txt"
printf 'Nested document\n' > "$DEFAULT_SOURCE_DIR/nested folder/child-note.txt"
printf 'Deep document\n' > "$DEFAULT_SOURCE_DIR/nested folder/deep folder/deep-note.txt"

# Execute without --tree.
output="$(zsh -f "$SCRIPT_PATH" "$DEFAULT_SOURCE_DIR" 2>&1)"
actual_exit_code=$?

assert_equal \
    0 \
    "$actual_exit_code" \
    "Default mode completes successfully"

assert_directory_exists \
    "$DEFAULT_OUTPUT_DIR" \
    "Default mode creates the output root"

assert_file_exists \
    "$DEFAULT_OUTPUT_DIR/root-note.md" \
    "Default mode converts files directly inside the source folder"

assert_directory_not_exists \
    "$DEFAULT_OUTPUT_DIR/nested folder Markdown" \
    "Default mode does not replicate nested directories"

assert_directory_not_exists \
    "$DEFAULT_OUTPUT_DIR/empty folder Markdown" \
    "Default mode does not replicate empty directories"

assert_file_not_exists \
    "$DEFAULT_OUTPUT_DIR/nested folder Markdown/child-note.md" \
    "Default mode does not convert files inside nested directories"

assert_contains \
    "Current folder only" \
    "$output" \
    "The summary identifies the default processing mode"

DEFAULT_CALLS="$(wc -l < "$MOCK_LOG" | tr -d '[:space:]')"

assert_equal \
    1 \
    "$DEFAULT_CALLS" \
    "Default mode invokes MarkItDown exactly once"

# --------------------------------------------------
# Test 2: --tree after the source folder
# --------------------------------------------------

TREE_AFTER_SOURCE_DIR="$TEMP_DIR/tree after source"
TREE_AFTER_OUTPUT_DIR="$TREE_AFTER_SOURCE_DIR/${TREE_AFTER_SOURCE_DIR:t} Markdown"

mkdir -p "$TREE_AFTER_SOURCE_DIR/nested folder/deep folder" || {
    print -u2 -- "Error: Could not prepare tree-after source."
    exit 2
}

printf 'Root document\n' > "$TREE_AFTER_SOURCE_DIR/root-note.txt"
printf 'Nested document\n' > "$TREE_AFTER_SOURCE_DIR/nested folder/child-note.txt"
printf 'Deep document\n' > "$TREE_AFTER_SOURCE_DIR/nested folder/deep folder/deep-note.txt"

: > "$MOCK_LOG"

# Execute with --tree after the source folder.
output="$(zsh -f "$SCRIPT_PATH" "$TREE_AFTER_SOURCE_DIR" --tree 2>&1)"
actual_exit_code=$?

assert_equal \
    0 \
    "$actual_exit_code" \
    "--tree after the source folder completes successfully"

assert_file_exists \
    "$TREE_AFTER_OUTPUT_DIR/root-note.md" \
    "Tree mode converts files in the source root"

assert_file_exists \
    "$TREE_AFTER_OUTPUT_DIR/nested folder Markdown/child-note.md" \
    "Tree mode converts files in nested directories"

assert_file_exists \
    "$TREE_AFTER_OUTPUT_DIR/nested folder Markdown/deep folder Markdown/deep-note.md" \
    "Tree mode converts files in deeper directory levels"

assert_contains \
    "Tree (--tree)" \
    "$output" \
    "The summary identifies recursive processing mode"

TREE_AFTER_CALLS="$(wc -l < "$MOCK_LOG" | tr -d '[:space:]')"

assert_equal \
    3 \
    "$TREE_AFTER_CALLS" \
    "--tree after the source folder converts all three files exactly once"

nested_output_content=""
IFS= read -r nested_output_content < "$TREE_AFTER_OUTPUT_DIR/nested folder Markdown/child-note.md"

assert_equal \
    "Mock converted content" \
    "$nested_output_content" \
    "Nested converted output contains the expected content"

# --------------------------------------------------
# Test 3: --tree before the source folder
# --------------------------------------------------

TREE_BEFORE_SOURCE_DIR="$TEMP_DIR/tree before source"
TREE_BEFORE_OUTPUT_DIR="$TREE_BEFORE_SOURCE_DIR/${TREE_BEFORE_SOURCE_DIR:t} Markdown"

mkdir -p "$TREE_BEFORE_SOURCE_DIR/nested folder" || {
    print -u2 -- "Error: Could not prepare tree-before source."
    exit 2
}

printf 'Root document\n' > "$TREE_BEFORE_SOURCE_DIR/root-note.txt"
printf 'Nested document\n' > "$TREE_BEFORE_SOURCE_DIR/nested folder/child-note.txt"

: > "$MOCK_LOG"

# Execute with --tree before the source folder.
output="$(zsh -f "$SCRIPT_PATH" --tree "$TREE_BEFORE_SOURCE_DIR" 2>&1)"
actual_exit_code=$?

assert_equal \
    0 \
    "$actual_exit_code" \
    "--tree before the source folder completes successfully"

assert_file_exists \
    "$TREE_BEFORE_OUTPUT_DIR/root-note.md" \
    "--tree before the source folder converts root files"

assert_file_exists \
    "$TREE_BEFORE_OUTPUT_DIR/nested folder Markdown/child-note.md" \
    "--tree before the source folder converts nested files"

TREE_BEFORE_CALLS="$(wc -l < "$MOCK_LOG" | tr -d '[:space:]')"

assert_equal \
    2 \
    "$TREE_BEFORE_CALLS" \
    "--tree before the source folder converts both files exactly once"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
