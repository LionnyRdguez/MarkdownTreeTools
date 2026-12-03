#!/usr/bin/env zsh

# Unit tests for the shared assertion helpers.

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"

HELPERS_PATH="$TEST_DIR/test-helpers.zsh"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$HELPERS_PATH"

assert_helper_failure() {
    assert_exit_code 1 zsh -f -c \
        'source "$1"; shift; "$@"' \
        helper-test "$HELPERS_PATH" "$@"
}

# Positive assertions.

assert_equal "hello" "hello" "assert_equal accepts equal values"
assert_not_equal "hello" "world" "assert_not_equal accepts different values"
assert_contains "world" "hello world" "assert_contains finds a substring"
assert_not_contains "missing" "hello world" "assert_not_contains rejects absent substrings"

assert_file_exists "$SCRIPT_PATH" "assert_file_exists detects the merger script"
assert_file_not_exists "$TEST_DIR/nonexistent-file" "assert_file_not_exists detects missing files"

assert_directory_exists "$TEST_DIR" "assert_directory_exists detects existing directories"
assert_directory_not_exists "$TEST_DIR/nonexistent-directory" "assert_directory_not_exists detects missing directories"

assert_path_exists "$HELPERS_PATH" "assert_path_exists detects existing paths"
assert_path_not_exists "$TEST_DIR/nonexistent-path" "assert_path_not_exists detects missing paths"

assert_exit_code 0 true
assert_exit_code 7 sh -c "exit 7"

# Negative assertions.

assert_helper_failure assert_equal "expected" "actual"
assert_helper_failure assert_not_equal "same" "same"
assert_helper_failure assert_contains "missing" "hello world"
assert_helper_failure assert_not_contains "hello" "hello world"

assert_helper_failure assert_file_exists "$TEST_DIR/nonexistent-file"
assert_helper_failure assert_file_not_exists "$HELPERS_PATH"

assert_helper_failure assert_directory_exists "$TEST_DIR/nonexistent-directory"
assert_helper_failure assert_directory_not_exists "$TEST_DIR"

assert_helper_failure assert_path_exists "$TEST_DIR/nonexistent-path"
assert_helper_failure assert_path_not_exists "$HELPERS_PATH"

assert_helper_failure assert_exit_code 0 false

# Summary and argument validation.

assert_exit_code 2 zsh -f -c \
    'source "$1"; test_summary' \
    helper-test "$HELPERS_PATH"

assert_exit_code 1 zsh -f -c \
    'source "$1"; assert_equal expected actual; test_summary' \
    helper-test "$HELPERS_PATH"

assert_exit_code 2 zsh -f -c \
    'source "$1"; assert_equal only-one-argument' \
    helper-test "$HELPERS_PATH"

test_summary
