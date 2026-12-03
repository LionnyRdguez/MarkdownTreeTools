# Test Fixtures

This directory contains static input data shared by Markdown Merger tests.

## Fixtures

| Fixture | Purpose | Used by |
|---|---|---|
| `collection-basic/` | Root and nested Markdown files, hidden entries, empty directories and non-Markdown files | `test-collection-modes.test.zsh` |
| `file-filtering/` | Supported and unsupported extensions, case variations, hidden entries and a directory ending in `.md` | `test-file-filtering.test.zsh` |

## Usage

Tests must treat these fixtures as immutable source data.

Copy the required fixture into a temporary working directory before running
Markdown Merger. Never execute tests directly against the original fixture
directories or modify their contents.

Example:

    cp -R "$TEST_DIR/fixtures/collection-basic/." "$SOURCE_DIR/"

## Notes

- `.gitkeep` files preserve otherwise empty directories in Git.
- Hidden files and directories are intentional test inputs.
- Symbolic links and external targets are created dynamically by tests when
  their target paths need to be controlled.
- Race conditions, permission failures, signals and other runtime mutations
  should remain dynamically generated rather than stored as static fixtures.
