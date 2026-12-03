#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

MOCK_BIN="$WORK_DIR/mock-bin"
mkdir -p "$MOCK_BIN"

REAL_MKTEMP="$(command -v mktemp)"

# --------------------------------------------------
# Mock mktemp: record the temporary paths created
# by Markdown Merger.
# --------------------------------------------------

cat > "$MOCK_BIN/mktemp" <<'MOCK'
#!/bin/sh

IS_WORK_DIR=0
IS_OUTPUT_TEMP=0

for argument do
    case "$argument" in
        -d)
            IS_WORK_DIR=1
            ;;
        */.markdown-merger-output.*)
            IS_OUTPUT_TEMP=1
            ;;
    esac
done

RESULT="$("$MM_TEST_REAL_MKTEMP" "$@")" || exit $?

printf '%s\n' "$RESULT"

if [ "$IS_WORK_DIR" -eq 1 ]; then
    printf '%s\n' "$RESULT" > "$MM_TEST_WORK_DIR_MARKER"
fi

if [ "$IS_OUTPUT_TEMP" -eq 1 ]; then
    printf '%s\n' "$RESULT" > "$MM_TEST_OUTPUT_TMP_MARKER"
fi
MOCK

chmod +x "$MOCK_BIN/mktemp"

# --------------------------------------------------
# Mock mv: pause immediately before final publication.
# The controller will signal the main process and
# then release this command.
# --------------------------------------------------

cat > "$MOCK_BIN/mv" <<'MOCK'
#!/bin/sh

: > "$MM_TEST_MV_MARKER"

while [ ! -e "$MM_TEST_RELEASE_MV" ]; do
    sleep 0.01
done

# Do not publish the document during this test.
exit 0
MOCK

chmod +x "$MOCK_BIN/mv"

# --------------------------------------------------
# Helper: execute the merger and deliver a signal
# immediately before final document publication.
# --------------------------------------------------

run_signal_case() {
    local signal_name="$1"
    local expected_code="$2"
    local case_name="$3"

    local case_root="$WORK_DIR/$case_name"
    local source_dir="$case_root/$case_name"

    local output_dir="$source_dir/$case_name Markdown Merged"
    local document="$output_dir/${case_name}MarkdownContextTree.md"
    local source_file="$source_dir/input.md"

    local log_file="$case_root/process.log"
    local mv_marker="$case_root/mv-called"
    local release_marker="$case_root/release-mv"
    local work_marker="$case_root/work-dir-path"
    local output_tmp_marker="$case_root/output-temp-path"
    local status_file="$case_root/exit-status"

    mkdir -p "$source_dir"

    printf '%s\n' '# Signal test source' "SOURCE_${case_name}_MARKER" \
        > "$source_file"

    python3 - \
        "$SCRIPT_PATH" \
        "$source_dir" \
        "$log_file" \
        "$MOCK_BIN" \
        "$mv_marker" \
        "$release_marker" \
        "$work_marker" \
        "$output_tmp_marker" \
        "$status_file" \
        "$signal_name" \
        "$REAL_MKTEMP" <<'PY'
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

(
    script_path,
    source_dir,
    log_path,
    mock_bin,
    mv_marker,
    release_marker,
    work_marker,
    output_tmp_marker,
    status_file,
    signal_name,
    real_mktemp,
) = sys.argv[1:]

env = os.environ.copy()
env["PATH"] = mock_bin + os.pathsep + env["PATH"]
env["MM_TEST_REAL_MKTEMP"] = real_mktemp
env["MM_TEST_MV_MARKER"] = mv_marker
env["MM_TEST_RELEASE_MV"] = release_marker
env["MM_TEST_WORK_DIR_MARKER"] = work_marker
env["MM_TEST_OUTPUT_TMP_MARKER"] = output_tmp_marker

with open(log_path, "w", encoding="utf-8") as log:
    process = subprocess.Popen(
        ["zsh", "-f", script_path, "--tree", source_dir],
        stdout=log,
        stderr=subprocess.STDOUT,
        env=env,
        start_new_session=True,
    )

    marker = Path(mv_marker)
    deadline = time.monotonic() + 10

    while not marker.exists() and time.monotonic() < deadline:
        if process.poll() is not None:
            break
        time.sleep(0.02)

    if marker.exists() and process.poll() is None:
        delivered_signal = getattr(signal, "SIG" + signal_name)
        process.send_signal(delivered_signal)
    elif process.poll() is None:
        # Prevent a broken test from leaving a running process.
        process.kill()

    # Always release the mocked mv command.
    Path(release_marker).touch()

    try:
        return_code = process.wait(timeout=8)
    except subprocess.TimeoutExpired:
        process.kill()
        return_code = process.wait()

Path(status_file).write_text(str(return_code), encoding="utf-8")
PY

    local controller_status=$?

    assert_equal 0 "$controller_status"

    local actual_code="-999"
    [[ -f "$status_file" ]] && actual_code="$(cat "$status_file")"

    assert_equal "$expected_code" "$actual_code"
    assert_file_exists "$mv_marker"
    assert_file_exists "$work_marker"
    assert_file_exists "$output_tmp_marker"

    local recorded_work_dir="$case_root/missing-work-dir"
    local recorded_temp_output="$case_root/missing-output-temp"

    [[ -f "$work_marker" ]] && recorded_work_dir="$(cat "$work_marker")"
    [[ -f "$output_tmp_marker" ]] && recorded_temp_output="$(cat "$output_tmp_marker")"

    # Temporary resources must be removed by the EXIT cleanup.
    assert_path_not_exists "$recorded_work_dir"
    assert_path_not_exists "$recorded_temp_output"

    # The uncommitted output directory and final document must not remain.
    assert_directory_not_exists "$output_dir"
    assert_file_not_exists "$document"

    # The original source must remain unchanged.
    assert_file_exists "$source_file"
    assert_contains "SOURCE_${case_name}_MARKER" "$(cat "$source_file")"
}

# --------------------------------------------------
# SIGINT: expected exit code 130
# --------------------------------------------------

run_signal_case "INT" 130 "signal-int"

# --------------------------------------------------
# SIGTERM: expected exit code 143
# --------------------------------------------------

run_signal_case "TERM" 143 "signal-term"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
