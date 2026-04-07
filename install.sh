#!/bin/sh
# install.sh — claude-env installer
# https://github.com/sakinijino/claude-code-env
#
# Usage:
#   ./install.sh                 Interactive install
#   ./install.sh --statusline    Also install statusline to ~/.claude/
#   ./install.sh --dry-run       Show what would happen, no changes made
#   ./install.sh --force         Overwrite existing files

set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
CCENV_DIR="${CCENV_DIR:-$HOME/.config/ccenv}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
FISH_FUNCTIONS_DIR="$HOME/.config/fish/functions"
CLAUDE_DIR="$HOME/.claude"

DRY_RUN=0
FORCE=0
INSTALL_STATUSLINE=0

# ── Colors ────────────────────────────────────────────────────────────────────

if [ -t 1 ]; then
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    CYAN='\033[0;36m'
    RED='\033[0;31m'
    RESET='\033[0m'
    BOLD='\033[1m'
else
    GREEN='' YELLOW='' CYAN='' RED='' RESET='' BOLD=''
fi

info()    { printf "${CYAN}  →${RESET} %s\n" "$*"; }
ok()      { printf "${GREEN}  ✓${RESET} %s\n" "$*"; }
warn()    { printf "${YELLOW}  !${RESET} %s\n" "$*"; }
err()     { printf "${RED}  ✗${RESET} %s\n" "$*" >&2; }
header()  { printf "\n${BOLD}%s${RESET}\n" "$*"; }
dry_run() { printf "${YELLOW}  [dry-run]${RESET} %s\n" "$*"; }

# ── Parse arguments ───────────────────────────────────────────────────────────

for arg in "$@"; do
    case "$arg" in
        --dry-run)   DRY_RUN=1 ;;
        --force)     FORCE=1 ;;
        --statusline) INSTALL_STATUSLINE=1 ;;
        --help|-h)
            echo "Usage: ./install.sh [options]"
            echo ""
            echo "Options:"
            echo "  --statusline   Also install statusline scripts to ~/.claude/"
            echo "  --dry-run      Show what would happen, no changes made"
            echo "  --force        Overwrite existing files"
            echo "  --help         Show this help"
            exit 0
            ;;
        *)
            err "Unknown option: $arg"
            exit 1
            ;;
    esac
done

# ── Helpers ───────────────────────────────────────────────────────────────────

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        dry_run "$*"
    else
        eval "$@"
    fi
}

copy_file() {
    local src="$1" dst="$2" mode="${3:-}"
    if [ -f "$dst" ] && [ "$FORCE" -eq 0 ]; then
        ok "$(basename "$dst") already exists (use --force to overwrite)"
        return
    fi
    run "cp '$src' '$dst'"
    [ -n "$mode" ] && run "chmod $mode '$dst'"
    ok "Copied $(basename "$src") → $dst"
}

append_if_missing() {
    local marker="$1" line="$2" file="$3"
    if [ ! -f "$file" ]; then
        warn "$file not found, skipping"
        return
    fi
    if grep -qF "$marker" "$file" 2>/dev/null; then
        ok "$file already configured (skipping)"
        return
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
        dry_run "Append to $file: $line"
    else
        printf '\n%s\n%s\n' "$marker" "$line" >> "$file"
        ok "Configured $file"
    fi
}

# ── Main installation ─────────────────────────────────────────────────────────

printf "${BOLD}claude-env installer${RESET}\n"
[ "$DRY_RUN" -eq 1 ] && printf "${YELLOW}  Dry-run mode — no changes will be made${RESET}\n"

# 1. Create config directory
header "Config directory"
run "mkdir -p '$CCENV_DIR'"
run "chmod 700 '$CCENV_DIR'"
ok "$CCENV_DIR"

# 2. Copy function files
header "Shell function files"
run "mkdir -p '$CCENV_DIR'"
copy_file "$REPO_DIR/shell/ccenv.sh" "$CCENV_DIR/ccenv.sh" 644
copy_file "$REPO_DIR/bin/cclaunch" "$CCENV_DIR/cclaunch" 755

# 3. Install cclaunch to PATH
header "cclaunch in PATH"
run "mkdir -p '$BIN_DIR'"
if [ -f "$BIN_DIR/cclaunch" ] && [ "$FORCE" -eq 0 ]; then
    ok "$BIN_DIR/cclaunch already exists (use --force to overwrite)"
else
    run "cp '$CCENV_DIR/cclaunch' '$BIN_DIR/cclaunch'"
    ok "Installed cclaunch to $BIN_DIR/cclaunch"
fi

# 4. Set up credentials
header "Credentials"
if [ -f "$CCENV_DIR/credentials" ]; then
    ok "$CCENV_DIR/credentials already exists"
else
    copy_file "$REPO_DIR/credentials.template" "$CCENV_DIR/credentials" 600
    warn ""
    warn "Edit your credentials file before using ccenv:"
    warn "  \$EDITOR $CCENV_DIR/credentials"
    warn ""
fi

# 5. Shell configuration
header "Shell setup"
CURRENT_SHELL=$(basename "${SHELL:-sh}")
MARKER="# ccenv — added by claude-env installer"
SOURCE_LINE="[ -f \"\$HOME/.config/ccenv/ccenv.sh\" ] && . \"\$HOME/.config/ccenv/ccenv.sh\""

# Detect and configure shells
configured_any=0

# bash
if [ -f "$HOME/.bashrc" ]; then
    append_if_missing "$MARKER" "$SOURCE_LINE" "$HOME/.bashrc"
    configured_any=1
fi
if [ -f "$HOME/.bash_profile" ] && [ ! -f "$HOME/.bashrc" ]; then
    append_if_missing "$MARKER" "$SOURCE_LINE" "$HOME/.bash_profile"
    configured_any=1
fi

# zsh
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
if [ -f "$ZSHRC" ]; then
    append_if_missing "$MARKER" "$SOURCE_LINE" "$ZSHRC"
    configured_any=1
fi

# fish
if [ -d "$FISH_FUNCTIONS_DIR" ]; then
    copy_file "$REPO_DIR/shell/ccenv.fish" "$FISH_FUNCTIONS_DIR/ccenv.fish" 644
    # cclaunch is a POSIX script — fish uses it via PATH, no .fish needed
    configured_any=1
fi

if [ "$configured_any" -eq 0 ]; then
    warn "No shell config files found."
    warn "Manually add to your shell config:"
    warn "  $SOURCE_LINE"
fi

# Verify PATH will work
if ! echo ":${PATH}:" | grep -q ":${BIN_DIR}:"; then
    warn ""
    warn "$BIN_DIR is not in your PATH."
    warn "Add to your shell config: export PATH=\"\$HOME/.local/bin:\$PATH\""
fi

# 6. Statusline (optional)
if [ "$INSTALL_STATUSLINE" -eq 1 ]; then
    header "Statusline"
    run "mkdir -p '$CLAUDE_DIR'"
    copy_file "$REPO_DIR/statusline/statusline.sh" "$CLAUDE_DIR/statusline.sh" 755

    SETTINGS_FILE="$CLAUDE_DIR/settings.json"
    if [ -f "$SETTINGS_FILE" ]; then
        warn "settings.json already exists — add manually:"
        printf '  %s\n' '{'
        printf '  %s\n' '  "statusLine": {'
        printf '  %s\n' '    "type": "command",'
        printf '  %s\n' '    "command": "~/.claude/statusline.sh"'
        printf '  %s\n' '  }'
        printf '  %s\n' '}'
    else
        if [ "$DRY_RUN" -eq 0 ]; then
            cat > "$SETTINGS_FILE" <<'EOF'
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/statusline.sh"
  }
}
EOF
            ok "Created $SETTINGS_FILE"
        else
            dry_run "Create $SETTINGS_FILE with statusLine config"
        fi
    fi
fi

# ── Done ──────────────────────────────────────────────────────────────────────

header "Done!"
echo ""
echo "Next steps:"
echo "  1. Edit your credentials: \$EDITOR $CCENV_DIR/credentials"
echo "  2. Restart your shell or:"
echo "     bash/zsh: source ~/.bashrc  (or ~/.zshrc)"
echo "     fish:     exec fish"
echo ""
echo "Then use:"
echo "  ccenv                  Show current provider"
echo "  ccenv openrouter       Switch globally"
echo "  cclaunch openrouter    Session-only (parent shell unchanged)"
echo "  ccenv claude           Revert to official Anthropic"
