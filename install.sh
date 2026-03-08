#!/bin/sh
#
# install.sh — set up git-doc-hooks in a repository
#
# Usage:
#   cd your-repo
#   sh /path/to/git-doc-hooks/install.sh
#
# Options:
#   --sync-only     Install only sync-docs (no AI check)
#   --ai-only       Install only ai-doc-check (no sync check)
#   --force         Overwrite existing hooks without prompting
#

HOOKS_DIR="$(dirname "$0")/hooks"
TARGET_DIR=".githooks"
HOOK_FILE="$TARGET_DIR/pre-commit"

INSTALL_SYNC=1
INSTALL_AI=1
FORCE=0

for arg in "$@"; do
  case "$arg" in
    --sync-only) INSTALL_AI=0 ;;
    --ai-only)   INSTALL_SYNC=0 ;;
    --force)     FORCE=1 ;;
  esac
done

# ─── Checks ──────────────────────────────────────────────────────────────────

if [ ! -d ".git" ]; then
  echo "Error: not a git repository. Run this from your repo root."
  exit 1
fi

mkdir -p "$TARGET_DIR"

if [ -f "$HOOK_FILE" ] && [ "$FORCE" -eq 0 ]; then
  printf "  %s already exists. Append to it? [y/N] " "$HOOK_FILE"
  read -r answer
  case "$answer" in
    y|Y) MODE="append" ;;
    *)   echo "Aborted."; exit 1 ;;
  esac
else
  MODE="create"
fi

# ─── Write hook ──────────────────────────────────────────────────────────────

if [ "$MODE" = "create" ]; then
  printf '#!/bin/sh\n' > "$HOOK_FILE"
fi

if [ "$INSTALL_AI" -eq 1 ]; then
  printf '\n' >> "$HOOK_FILE"
  cat "$HOOKS_DIR/ai-doc-check" | grep -v '^#!' >> "$HOOK_FILE"
fi

if [ "$INSTALL_SYNC" -eq 1 ]; then
  printf '\n' >> "$HOOK_FILE"
  cat "$HOOKS_DIR/sync-docs" | grep -v '^#!' >> "$HOOK_FILE"
fi

chmod +x "$HOOK_FILE"

# ─── Git config ──────────────────────────────────────────────────────────────

git config core.hooksPath "$TARGET_DIR"

# ─── Example config files ────────────────────────────────────────────────────

if [ "$INSTALL_SYNC" -eq 1 ] && [ ! -f ".docpairs" ]; then
  cat > ".docpairs" <<'EOF'
# .docpairs — pairs of files that must always be committed together
# Format: FILE_A FILE_B
#
# CLAUDE.md copilot-instructions.md
EOF
  echo "  Created .docpairs (edit to configure your file pairs)"
fi

if [ "$INSTALL_AI" -eq 1 ] && [ ! -f ".ai-doc-check" ]; then
  cat > ".ai-doc-check" <<'EOF'
# .ai-doc-check — configuration for the ai-doc-check hook
#
# DOC_FILE=CLAUDE.md
# WATCH_EXTENSIONS=ts,tsx,js,jsx,py,go,rs
# MAX_DIFF_CHARS=12000
# LLM_CMD=claude -p
EOF
  echo "  Created .ai-doc-check (edit to configure)"
fi

# ─── Done ────────────────────────────────────────────────────────────────────

echo ""
echo "  Installed to $HOOK_FILE"
echo "  Git hooks path set to $TARGET_DIR"
echo ""
echo "  Next steps:"
[ "$INSTALL_SYNC" -eq 1 ] && echo "  1. Edit .docpairs to define your file pairs"
[ "$INSTALL_AI" -eq 1 ]   && echo "  2. Edit .ai-doc-check to configure the AI check (optional)"
[ "$INSTALL_AI" -eq 1 ]   && echo "  3. Ensure 'claude' CLI is installed: https://claude.ai/code"
echo ""
