#!/usr/bin/env zsh

# Shared assertion helpers for MarkdownMerger tests.

if [[ -n "${MARKDOWN_MERGER_TEST_HELPERS_LOADED:-}" ]]; then
    return 0
fi

typeset -g MARKDOWN_MERGER_TEST_HELPERS_LOADED=1

typeset -gi MM_TEST_ASSERTIONS_TOTAL=0
typeset -gi MM_TEST_ASSERTIONS_PASSED=0
typeset -gi MM_TEST_ASSERTIONS_FAILED=0

_mm_test_record() {
    local result="$1"
    local message="$2"

    (( ++MM_TEST_ASSERTIONS_TOTAL ))

    if [[ "$result" == "PASS" ]]; then
        (( ++MM_TEST_ASSERTIONS_PASSED ))
        print -- "[PASS] $message"
        return 0
    fi

    (( ++MM_TEST_ASSERTIONS_FAILED ))
    print -u2 -- "[FAIL] $message"
    return 1
}

assert_equal() {
    if (( $# < 2 || $# > 3 )); then
        _mm_test_record "FAIL" \
            "assert_equal requires EXPECTED, ACTUAL and an optional MESSAGE"
        return 2
    fi

    local expected="$1"
    local actual="$2"
    local message="${3:-Values are equal}"

    if [[ "$expected" == "$actual" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" \
            "${3:-Expected ${(q)expected}, received ${(q)actual}}"
    fi
}

assert_not_equal() {
    if (( $# < 2 || $# > 3 )); then
        _mm_test_record "FAIL" \
            "assert_not_equal requires VALUE1, VALUE2 and an optional MESSAGE"
        return 2
    fi

    local value1="$1"
    local value2="$2"
    local message="${3:-Values are different}"

    if [[ "$value1" != "$value2" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "${3:-Both values are ${(q)value1}}"
    fi
}

assert_contains() {
    if (( $# < 2 || $# > 3 )); then
        _mm_test_record "FAIL" \
            "assert_contains requires NEEDLE, HAYSTACK and an optional MESSAGE"
        return 2
    fi

    local needle="$1"
    local haystack="$2"
    local message="${3:-Expected text was found}"

    if [[ "$haystack" == *"$needle"* ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" \
            "${3:-Expected text was not found: ${(q)needle}}"
    fi
}

assert_not_contains() {
    if (( $# < 2 || $# > 3 )); then
        _mm_test_record "FAIL" \
            "assert_not_contains requires NEEDLE, HAYSTACK and an optional MESSAGE"
        return 2
    fi

    local needle="$1"
    local haystack="$2"
    local message="${3:-Unexpected text was not found}"

    if [[ "$haystack" != *"$needle"* ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" \
            "${3:-Unexpected text was found: ${(q)needle}}"
    fi
}

assert_file_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_file_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-File exists: ${(q)path}}"

    if [[ -f "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "File does not exist: ${(q)path}"
    fi
}

assert_file_not_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_file_not_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-File does not exist: ${(q)path}}"

    if [[ ! -e "$path" && ! -L "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "File unexpectedly exists: ${(q)path}"
    fi
}

assert_directory_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_directory_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-Directory exists: ${(q)path}}"

    if [[ -d "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "Directory does not exist: ${(q)path}"
    fi
}

assert_directory_not_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_directory_not_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-Directory does not exist: ${(q)path}}"

    if [[ ! -d "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "Directory unexpectedly exists: ${(q)path}"
    fi
}

assert_path_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_path_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-Path exists: ${(q)path}}"

    if [[ -e "$path" || -L "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "Path does not exist: ${(q)path}"
    fi
}

assert_path_not_exists() {
    if (( $# < 1 || $# > 2 )); then
        _mm_test_record "FAIL" \
            "assert_path_not_exists requires PATH and an optional MESSAGE"
        return 2
    fi

    local path="$1"
    local message="${2:-Path does not exist: ${(q)path}}"

    if [[ ! -e "$path" && ! -L "$path" ]]; then
        _mm_test_record "PASS" "$message"
    else
        _mm_test_record "FAIL" "Path unexpectedly exists: ${(q)path}"
    fi
}

assert_exit_code() {
    if (( $# < 2 )); then
        _mm_test_record "FAIL" \
            "assert_exit_code requires EXPECTED_STATUS and a COMMAND"
        return 2
    fi

    local expected="$1"
    shift

    local actual
    local command_description="$*"

    if ( "$@" ) >/dev/null 2>&1; then
        actual=0
    else
        actual=$?
    fi

    if [[ "$expected" == "$actual" ]]; then
        _mm_test_record "PASS" \
            "Command returned expected exit code $expected: $command_description"
    else
        _mm_test_record "FAIL" \
            "Command returned $actual instead of $expected: $command_description"
    fi
}

test_summary() {
    print ""
    print "----------------------------------------"
    print " Test Assertions Summary"
    print "----------------------------------------"
    print "Total:  $MM_TEST_ASSERTIONS_TOTAL"
    print "Passed: $MM_TEST_ASSERTIONS_PASSED"
    print "Failed: $MM_TEST_ASSERTIONS_FAILED"
    print "----------------------------------------"

    if (( MM_TEST_ASSERTIONS_TOTAL == 0 )); then
        print -u2 -- "Error: No assertions were executed."
        return 2
    fi

    (( MM_TEST_ASSERTIONS_FAILED > 0 )) && return 1
    return 0
}
