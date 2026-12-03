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
# Mock mktemp
# --------------------------------------------------

cat > "$MOCK_BIN/mktemp" <<'MOCK'
#!/bin/sh

if [ "$1" = "-d" ]; then
    case "$MM_TEST_MKTEMP_MODE" in
        fail-workspace)
            : > "$MM_TEST_ATTEMPT_MARKER"
            printf 'mktemp: simulated workspace creation failure\n' >&2
            exit 1
            ;;
        fail-initialization)
            RESULT="$("$MM_TEST_REAL_MKTEMP" "$@")" || exit 1

            # Force the first workspace initialization redirection to fail.
            command mkdir -- "$RESULT/manifest" || exit 1

            printf '%s\n' "$RESULT" > "$MM_TEST_WORK_DIR_MARKER"
            printf '%s\n' "$RESULT"
            exit 0
            ;;
    esac
fi

exec "$MM_TEST_REAL_MKTEMP" "$@"
MOCK

chmod +x "$MOCK_BIN/mktemp"

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_workspace_case() {
    local mode="$1"
    local source_dir="$2"
    local log_file="$3"
    local marker_file="$4"
    local work_dir_marker="$5"

    if PATH="$MOCK_BIN:$PATH" \
        MM_TEST_REAL_MKTEMP="$REAL_MKTEMP" \
        MM_TEST_MKTEMP_MODE="$mode" \
        MM_TEST_ATTEMPT_MARKER="$marker_file" \
        MM_TEST_WORK_DIR_MARKER="$work_dir_marker" \
        zsh -f "$SCRIPT_PATH" --tree "$source_dir" \
        > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# Scenario 1: workspace directory creation fails
# --------------------------------------------------

CREATE_SOURCE="$WORK_DIR/workspace-create"
CREATE_OUTPUT="$CREATE_SOURCE/workspace-create Markdown Merged"
CREATE_MARKER="$WORK_DIR/workspace-create-attempted"
CREATE_LOG="$WORK_DIR/workspace-create.log"

mkdir -p "$CREATE_SOURCE"

printf '%s\n' '# Workspace creation source' 'WORKSPACE_CREATE_SOURCE_MARKER' \
    > "$CREATE_SOURCE/input.md"

run_workspace_case \
    fail-workspace \
    "$CREATE_SOURCE" \
    "$CREATE_LOG" \
    "$CREATE_MARKER" \
    "$WORK_DIR/unused-work-dir-marker"

CREATE_LOG_CONTENT="$(cat "$CREATE_LOG")"

assert_equal 2 "$RUN_EXIT_CODE"
assert_file_exists "$CREATE_MARKER"
assert_contains 'could not create the temporary working directory' "$CREATE_LOG_CONTENT"
assert_directory_not_exists "$CREATE_OUTPUT"
assert_file_exists "$CREATE_SOURCE/input.md"
assert_contains 'WORKSPACE_CREATE_SOURCE_MARKER' \
    "$(cat "$CREATE_SOURCE/input.md")"

# --------------------------------------------------
# Scenario 2: workspace is created, but initialization
# of the manifest fails.
# --------------------------------------------------

INIT_SOURCE="$WORK_DIR/workspace-initialization"
INIT_OUTPUT="$INIT_SOURCE/workspace-initialization Markdown Merged"
INIT_MARKER="$WORK_DIR/workspace-initialization-attempted"
INIT_WORK_DIR_MARKER="$WORK_DIR/created-work-dir"
INIT_LOG="$WORK_DIR/workspace-initialization.log"

mkdir -p "$INIT_SOURCE"

printf '%s\n' '# Workspace initialization source' 'WORKSPACE_INIT_SOURCE_MARKER' \
    > "$INIT_SOURCE/input.md"

run_workspace_case \
    fail-initialization \
    "$INIT_SOURCE" \
    "$INIT_LOG" \
    "$INIT_MARKER" \
    "$INIT_WORK_DIR_MARKER"

INIT_LOG_CONTENT="$(cat "$INIT_LOG")"

assert_equal 2 "$RUN_EXIT_CODE"
assert_file_exists "$INIT_WORK_DIR_MARKER"
assert_contains 'could not initialize a temporary file' "$INIT_LOG_CONTENT"
assert_directory_not_exists "$INIT_OUTPUT"
assert_file_exists "$INIT_SOURCE/input.md"
assert_contains 'WORKSPACE_INIT_SOURCE_MARKER' \
    "$(cat "$INIT_SOURCE/input.md")"

# The EXIT cleanup must remove the workspace created before initialization failed.
CREATED_WORK_DIR="$(cat "$INIT_WORK_DIR_MARKER")"
assert_path_not_exists "$CREATED_WORK_DIR"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
