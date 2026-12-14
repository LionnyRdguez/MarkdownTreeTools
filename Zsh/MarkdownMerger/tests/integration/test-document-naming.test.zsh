#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)" || exit 1
trap 'command rm -rf -- "$WORK_DIR"' EXIT

typeset -i CASE_NUMBER=0

# --------------------------------------------------
# Document naming test cases
# --------------------------------------------------

run_naming_case() {
    local source_name="$1"
    local mode="$2"
    local output_dir_name="$3"
    local expected_suffix="$4"

    (( ++CASE_NUMBER ))

    local case_dir="$WORK_DIR/case-$CASE_NUMBER"
    local source_dir="$case_dir/$source_name"
    local output_dir="$source_dir/$output_dir_name"
    local document="$output_dir/$source_name $expected_suffix.md"
    local log="$case_dir.log"
    local exit_code

    command mkdir -p "$source_dir" || {
        print -u2 -- "Could not create source directory: $source_dir"
        return 1
    }

    printf '%s\n' '# Naming test' 'DOCUMENT_NAMING_MARKER' \
        > "$source_dir/source.md"

    # Execute MarkdownMerger in the selected mode.
    if [[ "$mode" == "tree" ]]; then
        if zsh -f "$SCRIPT_PATH" --tree "$source_dir" > "$log" 2>&1; then
            exit_code=0
        else
            exit_code=$?
        fi
    else
        if zsh -f "$SCRIPT_PATH" "$source_dir" > "$log" 2>&1; then
            exit_code=0
        else
            exit_code=$?
        fi
    fi

    assert_equal 0 "$exit_code"
    assert_directory_exists "$output_dir"
    assert_file_exists "$document"
}

# --------------------------------------------------
# Names containing spaces
# --------------------------------------------------

run_naming_case \
    "Psico educativa" \
    "default" \
    "Psico educativa Markdown Merged" \
    "Context"

run_naming_case \
    "Psico educativa" \
    "tree" \
    "Psico educativa Markdown Merged" \
    "Context_Tree"

# --------------------------------------------------
# Names containing the word Markdown
# --------------------------------------------------

run_naming_case \
    "Research Markdown" \
    "default" \
    "Research Markdown Merged" \
    "Context"

run_naming_case \
    "Research Markdown" \
    "tree" \
    "Research Markdown Merged" \
    "Context_Tree"

# --------------------------------------------------
# Names ending with Markdown without a preceding space
# --------------------------------------------------

run_naming_case \
    "ProjectMarkdown" \
    "default" \
    "ProjectMarkdown Merged" \
    "Context"

run_naming_case \
    "ProjectMarkdown" \
    "tree" \
    "ProjectMarkdown Merged" \
    "Context_Tree"

# --------------------------------------------------
# Source directory named Markdown
# --------------------------------------------------

run_naming_case \
    "Markdown" \
    "default" \
    "Markdown Merged" \
    "Context"

run_naming_case \
    "Markdown" \
    "tree" \
    "Markdown Merged" \
    "Context_Tree"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
