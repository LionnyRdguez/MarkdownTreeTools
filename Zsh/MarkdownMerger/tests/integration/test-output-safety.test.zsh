#!/usr/bin/env zsh

emulate -LR zsh

TEST_DIR="${0:A:h:h}"
PROJECT_ROOT="${TEST_DIR:h}"
SCRIPT_PATH="$PROJECT_ROOT/MarkdownMerger.zsh"

source "$TEST_DIR/test-helpers.zsh"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# --------------------------------------------------
# Helper
# --------------------------------------------------

run_merger() {
    local log_file="$1"
    shift

    if zsh -f "$SCRIPT_PATH" "$@" > "$log_file" 2>&1; then
        RUN_EXIT_CODE=0
    else
        RUN_EXIT_CODE=$?
    fi
}

# --------------------------------------------------
# No Markdown files: no output must be created
# --------------------------------------------------

NO_MD_SOURCE="$WORK_DIR/empty-source"
mkdir -p "$NO_MD_SOURCE/.hidden"

printf '%s\n' 'Plain text only.' > "$NO_MD_SOURCE/notes.txt"
printf '%s\n' 'Hidden Markdown.' > "$NO_MD_SOURCE/.hidden/secret.md"

NO_MD_OUTPUT_DIR="$NO_MD_SOURCE/empty-source Markdown Merged"
NO_MD_DOCUMENT="$NO_MD_OUTPUT_DIR/empty-sourceMarkdownContext.md"
NO_MD_LOG="$WORK_DIR/no-markdown.log"

run_merger "$NO_MD_LOG" "$NO_MD_SOURCE"

assert_equal 0 "$RUN_EXIT_CODE"
assert_directory_not_exists "$NO_MD_OUTPUT_DIR"
assert_file_not_exists "$NO_MD_DOCUMENT"
assert_contains 'No Markdown files found.' "$(cat "$NO_MD_LOG")"

# --------------------------------------------------
# Existing output directory must not be reused
# Even when the source contains no Markdown files
# --------------------------------------------------

EXISTING_DIR_SOURCE="$WORK_DIR/preexisting-dir"
EXISTING_DIR_OUTPUT="$EXISTING_DIR_SOURCE/preexisting-dir Markdown Merged"
EXISTING_DIR_SENTINEL="$EXISTING_DIR_OUTPUT/keep.txt"
EXISTING_DIR_DOCUMENT="$EXISTING_DIR_OUTPUT/preexisting-dirMarkdownContext.md"

mkdir -p "$EXISTING_DIR_OUTPUT"
printf '%s\n' 'KEEP_EXISTING_DIRECTORY' > "$EXISTING_DIR_SENTINEL"
printf '%s\n' 'Nothing to merge.' > "$EXISTING_DIR_SOURCE/notes.txt"

run_merger "$WORK_DIR/existing-directory.log" "$EXISTING_DIR_SOURCE"

assert_equal 2 "$RUN_EXIT_CODE"
assert_directory_exists "$EXISTING_DIR_OUTPUT"
assert_file_exists "$EXISTING_DIR_SENTINEL"
assert_equal 'KEEP_EXISTING_DIRECTORY' "$(cat "$EXISTING_DIR_SENTINEL")"
assert_file_not_exists "$EXISTING_DIR_DOCUMENT"

# --------------------------------------------------
# A regular file at the output directory path is protected
# --------------------------------------------------

EXISTING_FILE_SOURCE="$WORK_DIR/preexisting-file"
EXISTING_FILE_OUTPUT="$EXISTING_FILE_SOURCE/preexisting-file Markdown Merged"

mkdir -p "$EXISTING_FILE_SOURCE"
printf '%s\n' 'SOURCE_MARKER' > "$EXISTING_FILE_SOURCE/input.md"
printf '%s\n' 'KEEP_EXISTING_FILE' > "$EXISTING_FILE_OUTPUT"

run_merger "$WORK_DIR/existing-file.log" "$EXISTING_FILE_SOURCE"

if [[ -f "$EXISTING_FILE_OUTPUT" ]]; then
    OUTPUT_IS_FILE=1
else
    OUTPUT_IS_FILE=0
fi

assert_equal 2 "$RUN_EXIT_CODE"
assert_equal 1 "$OUTPUT_IS_FILE"
assert_equal 'KEEP_EXISTING_FILE' "$(cat "$EXISTING_FILE_OUTPUT")"
assert_directory_not_exists "$EXISTING_FILE_OUTPUT"

# --------------------------------------------------
# A symbolic link at the output path must not be followed
# --------------------------------------------------

SYMLINK_SOURCE="$WORK_DIR/preexisting-symlink"
EXTERNAL_DIR="$WORK_DIR/external-target"
SYMLINK_OUTPUT="$SYMLINK_SOURCE/preexisting-symlink Markdown Merged"
EXTERNAL_SENTINEL="$EXTERNAL_DIR/external-keep.txt"

mkdir -p "$SYMLINK_SOURCE" "$EXTERNAL_DIR"

printf '%s\n' 'SOURCE_MARKER' > "$SYMLINK_SOURCE/input.md"
printf '%s\n' 'KEEP_EXTERNAL_DIRECTORY' > "$EXTERNAL_SENTINEL"

ln -s "$EXTERNAL_DIR" "$SYMLINK_OUTPUT"

run_merger "$WORK_DIR/existing-symlink.log" "$SYMLINK_SOURCE"

if [[ -L "$SYMLINK_OUTPUT" ]]; then
    OUTPUT_IS_SYMLINK=1
else
    OUTPUT_IS_SYMLINK=0
fi

assert_equal 2 "$RUN_EXIT_CODE"
assert_equal 1 "$OUTPUT_IS_SYMLINK"
assert_file_exists "$EXTERNAL_SENTINEL"
assert_equal 'KEEP_EXTERNAL_DIRECTORY' "$(cat "$EXTERNAL_SENTINEL")"

# --------------------------------------------------
# Running the merger twice must not overwrite its output
# --------------------------------------------------

REPEAT_SOURCE="$WORK_DIR/repeat-run"
REPEAT_OUTPUT="$REPEAT_SOURCE/repeat-run Markdown Merged"
REPEAT_DOCUMENT="$REPEAT_OUTPUT/repeat-runMarkdownContext.md"

mkdir -p "$REPEAT_SOURCE"
printf '%s\n' '# Original document' 'ORIGINAL_CONTENT_MARKER' \
    > "$REPEAT_SOURCE/input.md"

run_merger "$WORK_DIR/first-run.log" "$REPEAT_SOURCE"
FIRST_RUN_EXIT_CODE="$RUN_EXIT_CODE"

assert_equal 0 "$FIRST_RUN_EXIT_CODE"
assert_file_exists "$REPEAT_DOCUMENT"

if [[ -f "$REPEAT_DOCUMENT" ]]; then
    ORIGINAL_OUTPUT="$(< "$REPEAT_DOCUMENT")"
else
    ORIGINAL_OUTPUT=""
fi

run_merger "$WORK_DIR/second-run.log" "$REPEAT_SOURCE"
SECOND_RUN_EXIT_CODE="$RUN_EXIT_CODE"

if [[ -f "$REPEAT_DOCUMENT" ]]; then
    SECOND_OUTPUT="$(< "$REPEAT_DOCUMENT")"
else
    SECOND_OUTPUT=""
fi

assert_equal 2 "$SECOND_RUN_EXIT_CODE"
assert_equal "$ORIGINAL_OUTPUT" "$SECOND_OUTPUT"

# --------------------------------------------------
# Source names ending in Markdown are handled correctly
# --------------------------------------------------

NAMED_SOURCE="$WORK_DIR/archive mArKdOwN"
NAMED_OUTPUT="$NAMED_SOURCE/archive mArKdOwN Merged"
NAMED_DOCUMENT="$NAMED_OUTPUT/archiveMarkdownContext.md"

mkdir -p "$NAMED_SOURCE"
printf '%s\n' '# Archive document' 'ARCHIVE_CONTENT_MARKER' \
    > "$NAMED_SOURCE/archive.md"

run_merger "$WORK_DIR/named-source.log" "$NAMED_SOURCE"

assert_equal 0 "$RUN_EXIT_CODE"
assert_directory_exists "$NAMED_OUTPUT"
assert_file_exists "$NAMED_DOCUMENT"

# --------------------------------------------------
# Report results
# --------------------------------------------------

test_summary
