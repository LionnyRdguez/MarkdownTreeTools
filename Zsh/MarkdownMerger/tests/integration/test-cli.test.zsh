#!/usr/bin/env zsh

# Integration tests for the MarkdownMerger command-line interface.

emulate -LR zsh

# --------------------------------------------------
# Paths and test environment
# --------------------------------------------------

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"

source "$TEST_DIR/test-helpers.zsh"

SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

TEMP_DIR="$(mktemp -d)" || {
    print -u2 -- "Error: Could not create temporary test directory."
    exit 2
}

cleanup() {
    rm -rf -- "$TEMP_DIR"
}

trap cleanup EXIT

EMPTY_SOURCE="$TEMP_DIR/empty source"
REGULAR_FILE="$TEMP_DIR/not-a-directory"

mkdir -p "$EMPTY_SOURCE" || exit 2
: > "$REGULAR_FILE"

typeset -i CASE_NUMBER=0

# --------------------------------------------------
# CLI test helper
# --------------------------------------------------

run_cli_case() {
    local description="$1"
    local expected_exit_code="$2"
    local expected_output="$3"

    shift 3

    (( ++CASE_NUMBER ))

    local output_file="$TEMP_DIR/cli-case-${CASE_NUMBER}.log"
    local actual_exit_code
    local command_output

    zsh -f "$SCRIPT_PATH" "$@" > "$output_file" 2>&1
    actual_exit_code=$?

    assert_equal \
        "$expected_exit_code" \
        "$actual_exit_code" \
        "$description: exit code"

    if [[ -n "$expected_output" ]]; then
        command_output="$(command cat -- "$output_file")"

        assert_contains \
            "$expected_output" \
            "$command_output" \
            "$description: output"
    fi
}

# --------------------------------------------------
# Help options
# --------------------------------------------------

run_cli_case \
    "--help displays the usage information" \
    0 \
    "Usage:" \
    --help

run_cli_case \
    "-h displays the usage information" \
    0 \
    "Usage:" \
    -h

# The help output must describe both supported processing options.
help_output="$(zsh -f "$SCRIPT_PATH" --help 2>&1)"

assert_contains \
    "--tree" \
    "$help_output" \
    "Help documents the recursive collection option"

assert_contains \
    "--continue" \
    "$help_output" \
    "Help documents the error recovery option"

# --------------------------------------------------
# Unknown and repeated options
# --------------------------------------------------

run_cli_case \
    "Unknown options are rejected" \
    2 \
    "unknown option" \
    --unknown-option

run_cli_case \
    "Repeated --tree options are rejected" \
    2 \
    "the --tree option was repeated" \
    --tree --tree

run_cli_case \
    "Repeated --continue options are rejected" \
    2 \
    "the --continue option was repeated" \
    --continue --continue

# --------------------------------------------------
# Directory argument validation
# --------------------------------------------------

run_cli_case \
    "Multiple directory arguments are rejected" \
    2 \
    "more than one directory argument" \
    first second

run_cli_case \
    "A nonexistent source directory is rejected" \
    2 \
    "does not exist or is not a directory" \
    "$TEMP_DIR/nonexistent-directory"

run_cli_case \
    "A regular file is rejected as a source directory" \
    2 \
    "does not exist or is not a directory" \
    "$REGULAR_FILE"

# The source directory itself cannot be a symbolic link.
SOURCE_LINK="$TEMP_DIR/source-link"

ln -s "$EMPTY_SOURCE" "$SOURCE_LINK" || {
    print -u2 -- "Error: Could not create source symbolic link."
    exit 2
}

run_cli_case \
    "A symbolic link used as the source directory is rejected" \
    2 \
    "cannot be a symbolic link" \
    "$SOURCE_LINK"

run_cli_case \
    "The filesystem root is rejected as a source directory" \
    2 \
    "filesystem root cannot be used" \
    /

# --------------------------------------------------
# Argument ordering
# --------------------------------------------------

run_cli_case \
    "--tree after the directory is rejected" \
    2 \
    "options must appear before the directory argument" \
    "$EMPTY_SOURCE" --tree

run_cli_case \
    "--continue after the directory is rejected" \
    2 \
    "options must appear before the directory argument" \
    "$EMPTY_SOURCE" --continue

run_cli_case \
    "The help option cannot be combined with a directory" \
    2 \
    "help option must be used on its own" \
    --help "$EMPTY_SOURCE"

# --------------------------------------------------
# Valid option combinations
# --------------------------------------------------

run_cli_case \
    "--tree followed by --continue is accepted" \
    0 \
    "No Markdown files found." \
    --tree --continue "$EMPTY_SOURCE"

run_cli_case \
    "--continue followed by --tree is accepted" \
    0 \
    "No Markdown files found." \
    --continue --tree "$EMPTY_SOURCE"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
