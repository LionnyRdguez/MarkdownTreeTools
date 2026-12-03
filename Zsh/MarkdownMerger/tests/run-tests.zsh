#!/usr/bin/env zsh

# Main test runner for MarkdownMerger.
# Executes unit and integration tests and generates execution reports.

emulate -LR zsh
setopt null_glob

TEST_DIR="${0:A:h}"
PROJECT_ROOT="${TEST_DIR:h}"

RESULTS_DIR="$TEST_DIR/results"
LATEST_LOG="$RESULTS_DIR/latest-run.log"
LATEST_SUMMARY="$RESULTS_DIR/latest-summary.md"

typeset -a test_files
typeset -a SUMMARY_ROWS

typeset -i TOTAL_TESTS=0
typeset -i PASSED_TESTS=0
typeset -i FAILED_TESTS=0

typeset -i TOTAL_ASSERTIONS=0
typeset -i PASSED_ASSERTIONS=0
typeset -i FAILED_ASSERTIONS=0

typeset -i ASSERT_TOTAL=0
typeset -i ASSERT_PASSED=0
typeset -i ASSERT_FAILED=0
typeset -i TEST_EXIT_CODE=0
typeset -i SUMMARY_VALID=0

# --------------------------------------------------
# Discover tests
# --------------------------------------------------

test_files=(
    "$TEST_DIR"/unit/*.test.zsh
    "$TEST_DIR"/integration/*.test.zsh
)

if (( ${#test_files[@]} == 0 )); then
    print -u2 -- "Error: No test files were found."
    exit 2
fi

# --------------------------------------------------
# Validate project and results directories
# --------------------------------------------------

if ! cd "$PROJECT_ROOT"; then
    print -u2 -- "Error: Could not access project root: $PROJECT_ROOT"
    exit 2
fi

if ! command mkdir -p "$RESULTS_DIR"; then
    print -u2 -- "Error: Could not create the results directory."
    exit 2
fi

# --------------------------------------------------
# Temporary execution workspace
# --------------------------------------------------

RUN_TMP_DIR="$(command mktemp -d "${TMPDIR:-/tmp}/markdown-merger-tests.XXXXXXXX")" || {
    print -u2 -- "Error: Could not create the test runner temporary directory."
    exit 2
}

trap 'command rm -rf -- "$RUN_TMP_DIR"' EXIT

# --------------------------------------------------
# Run metadata
# --------------------------------------------------

STARTED_AT="$(command date -u '+%Y-%m-%d %H:%M:%S UTC')"
START_EPOCH="$(command date +%s)"

: > "$LATEST_LOG" || {
    print -u2 -- "Error: Could not initialize the test log."
    exit 2
}

log_line() {
    print -r -- "$1"
    print -r -- "$1" >> "$LATEST_LOG"
}

log_line "========================================"
log_line " MarkdownMerger - Test Suite"
log_line "========================================"
log_line ""
log_line "Started: $STARTED_AT"
log_line "Test files discovered: ${#test_files[@]}"
log_line ""

# --------------------------------------------------
# Execute every test independently
# --------------------------------------------------

for test_file in "${test_files[@]}"; do
    (( ++TOTAL_TESTS ))

    test_name="${test_file#$TEST_DIR/}"
    test_output="$RUN_TMP_DIR/test-${TOTAL_TESTS}.log"

    log_line "----------------------------------------"
    log_line "Running: $test_name"
    log_line "----------------------------------------"

    if zsh -f "$test_file" > "$test_output" 2>&1; then
        TEST_EXIT_CODE=0
    else
        TEST_EXIT_CODE=$?
    fi

    # Display and preserve the complete test output.
    command cat -- "$test_output"
    command cat -- "$test_output" >> "$LATEST_LOG"

    # --------------------------------------------------
    # Extract assertion summary
    # --------------------------------------------------

    ASSERT_TOTAL_RAW="$(
        sed -n 's/^[[:space:]]*Total:[[:space:]]*//p' "$test_output" | tail -n 1
    )"

    ASSERT_PASSED_RAW="$(
        sed -n 's/^[[:space:]]*Passed:[[:space:]]*//p' "$test_output" | tail -n 1
    )"

    ASSERT_FAILED_RAW="$(
        sed -n 's/^[[:space:]]*Failed:[[:space:]]*//p' "$test_output" | tail -n 1
    )"

    SUMMARY_VALID=1

    if [[ "$ASSERT_TOTAL_RAW" == <-> &&
          "$ASSERT_PASSED_RAW" == <-> &&
          "$ASSERT_FAILED_RAW" == <-> ]]; then

        ASSERT_TOTAL="$ASSERT_TOTAL_RAW"
        ASSERT_PASSED="$ASSERT_PASSED_RAW"
        ASSERT_FAILED="$ASSERT_FAILED_RAW"

    else
        SUMMARY_VALID=0
        ASSERT_TOTAL=0
        ASSERT_PASSED=0
        ASSERT_FAILED=0
    fi

    if (( SUMMARY_VALID )); then
        (( TOTAL_ASSERTIONS += ASSERT_TOTAL ))
        (( PASSED_ASSERTIONS += ASSERT_PASSED ))
        (( FAILED_ASSERTIONS += ASSERT_FAILED ))

        ASSERTION_LABEL="${ASSERT_PASSED}/${ASSERT_TOTAL}"
        ASSERTION_FAILED_LABEL="$ASSERT_FAILED"
    else
        ASSERTION_LABEL="N/A"
        ASSERTION_FAILED_LABEL="N/A"
    fi

    # --------------------------------------------------
    # Determine test status
    # --------------------------------------------------

    if (( TEST_EXIT_CODE == 0 &&
          SUMMARY_VALID == 1 &&
          ASSERT_FAILED == 0 &&
          ASSERT_PASSED == ASSERT_TOTAL )); then

        (( ++PASSED_TESTS ))
        TEST_STATUS="PASS"
        log_line "[PASS] $test_name"

    else
        (( ++FAILED_TESTS ))
        TEST_STATUS="FAIL"
        log_line "[FAIL] $test_name"

        if (( TEST_EXIT_CODE != 0 )); then
            log_line "Exit code: $TEST_EXIT_CODE"
        fi

        if (( ! SUMMARY_VALID )); then
            log_line "Warning: no valid assertion summary was found."
        fi
    fi

    SUMMARY_ROWS+=(
        "| $test_name | $TEST_STATUS | $ASSERTION_LABEL | $ASSERTION_FAILED_LABEL |"
    )

    log_line ""
done

# --------------------------------------------------
# Final totals
# --------------------------------------------------

FINISHED_AT="$(command date -u '+%Y-%m-%d %H:%M:%S UTC')"
END_EPOCH="$(command date +%s)"
DURATION_SECONDS=$(( END_EPOCH - START_EPOCH ))

log_line "========================================"
log_line " Test Summary"
log_line "========================================"
log_line "Total test files: $TOTAL_TESTS"
log_line "Passed: $PASSED_TESTS"
log_line "Failed: $FAILED_TESTS"
log_line ""
log_line "Total assertions: $TOTAL_ASSERTIONS"
log_line "Passed assertions: $PASSED_ASSERTIONS"
log_line "Failed assertions: $FAILED_ASSERTIONS"
log_line "Duration: ${DURATION_SECONDS}s"
log_line "Finished: $FINISHED_AT"
log_line "========================================"

# --------------------------------------------------
# Generate Markdown summary
# --------------------------------------------------

{
    print -r -- "# Markdown Merger - Test Results"
    print ""
    print -r -- "- **Started:** $STARTED_AT"
    print -r -- "- **Finished:** $FINISHED_AT"
    print -r -- "- **Duration:** ${DURATION_SECONDS}s"
    print -r -- "- **Test files discovered:** $TOTAL_TESTS"
    print ""

    print -r -- "## Test execution"
    print ""
    print -r -- "| Test file | Result | Assertions passed | Assertions failed |"
    print -r -- "|---|---|---:|---:|"

    for summary_row in "${SUMMARY_ROWS[@]}"; do
        print -r -- "$summary_row"
    done

    print ""
    print -r -- "## Totals"
    print ""
    print -r -- "| Metric | Result |"
    print -r -- "|---|---:|"
    print -r -- "| Test files | $TOTAL_TESTS |"
    print -r -- "| Tests passed | $PASSED_TESTS |"
    print -r -- "| Tests failed | $FAILED_TESTS |"
    print -r -- "| Assertions | $TOTAL_ASSERTIONS |"
    print -r -- "| Assertions passed | $PASSED_ASSERTIONS |"
    print -r -- "| Assertions failed | $FAILED_ASSERTIONS |"
    print ""
    print -r -- "Full execution output: \`latest-run.log\`"
    print ""
    print -r -- "Generated automatically by \`tests/run-tests.zsh\`."
} > "$LATEST_SUMMARY" || {
    log_line "Error: Could not write the Markdown test summary."
    exit 2
}

log_line ""
log_line "Reports generated:"
log_line "  $LATEST_LOG"
log_line "  $LATEST_SUMMARY"

# --------------------------------------------------
# Final exit status
# --------------------------------------------------

if (( FAILED_TESTS > 0 ||
      FAILED_ASSERTIONS > 0 ||
      PASSED_TESTS != TOTAL_TESTS )); then
    exit 1
fi

exit 0
