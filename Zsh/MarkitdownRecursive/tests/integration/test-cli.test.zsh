#!/usr/bin/env zsh

# Integration tests for the MarkitdownRecursive command-line interface.

emulate -LR zsh

# --------------------------------------------------
# Paths and test environment
# --------------------------------------------------

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"

HELPERS_PATH="$TEST_DIR/test-helpers.zsh"
SCRIPT_PATH="$PROJECT_ROOT/MarkitdownRecursive.zsh"

source "$HELPERS_PATH"

TEMP_DIR="$(mktemp -d)" || {
    print -u2 -- "Error: Could not create temporary test directory."
    exit 2
}

cleanup() {
    rm -rf -- "$TEMP_DIR"
}

trap cleanup EXIT

typeset -i CASE_NUMBER=0


# --------------------------------------------------
# CLI test helper
# --------------------------------------------------

# Runs the script once, captures its output and exit code,
# and verifies both against the expected results.
run_cli_case() {
    local description="$1"
    local expected_exit_code="$2"
    local expected_output="$3"

    shift 3

    (( ++CASE_NUMBER ))

    local output_file="$TEMP_DIR/cli-case-${CASE_NUMBER}.log"
    local actual_exit_code

    zsh -f "$SCRIPT_PATH" "$@" > "$output_file" 2>&1
    actual_exit_code=$?

    # Verify the process exit code.
    assert_equal \
        "$expected_exit_code" \
        "$actual_exit_code" \
        "$description: exit code"

    # Verify output only when an expected string was provided.
    if [[ -n "$expected_output" ]]; then
        local command_output
        command_output="$(< "$output_file")"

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


# --------------------------------------------------
# Invalid argument count
# --------------------------------------------------

run_cli_case \
    "Multiple arguments are rejected" \
    2 \
    "" \
    first second


# --------------------------------------------------
# Invalid source paths
# --------------------------------------------------

run_cli_case \
    "A nonexistent source directory is rejected" \
    2 \
    "" \
    "$TEMP_DIR/nonexistent-directory"


# A regular file must not be accepted as a source directory.
: > "$TEMP_DIR/source-file"

run_cli_case \
    "A regular file is rejected as a source directory" \
    2 \
    "" \
    "$TEMP_DIR/source-file"


# --------------------------------------------------
# Unknown and repeated options
# --------------------------------------------------

run_cli_case \
    "Unknown options are rejected" \
    2 \
    "" \
    --unknown-option

run_cli_case \
    "Repeated --tree options are rejected" \
    2 \
    "" \
    --tree --tree


# --------------------------------------------------
# Source directory paths beginning with a dash
# --------------------------------------------------

DASH_SOURCE_DIR="$TEMP_DIR/-source"

mkdir -p "$DASH_SOURCE_DIR" || {
    print -u2 -- "Error: Could not create dash-prefixed source directory."
    exit 2
}

printf 'CLI path test\n' > "$DASH_SOURCE_DIR/note.md"

(
    cd "$TEMP_DIR" || exit 99
    zsh -f "$SCRIPT_PATH" -- "-source" > "$TEMP_DIR/dash-path.log" 2>&1
)
actual_exit_code=$?

assert_equal \
    0 \
    "$actual_exit_code" \
    "The -- separator accepts a source directory beginning with a dash"

assert_file_exists \
    "$DASH_SOURCE_DIR/-source Markdown/note.md" \
    "The dash-prefixed source directory is processed correctly"

dash_path_output="$(cat "$TEMP_DIR/dash-path.log")"

assert_contains \
    "Process finished successfully." \
    "$dash_path_output" \
    "The dash-prefixed source directory finishes successfully"

assert_exit_code 0 cmp -s \
    "$DASH_SOURCE_DIR/note.md" \
    "$DASH_SOURCE_DIR/-source Markdown/note.md"


# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary