#!/bin/sh
# uninstall.sh — remove claude-env
# Does NOT remove ~/.config/ccenv/credentials (your API keys are yours to manage)

set -e

CCENV_DIR="${CCENV_DIR:-$HOME/.config/ccenv}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
FISH_FUNCTIONS_DIR="$HOME/.config/fish/functions"
MARKER="# ccenv — added by claude-env installer"

DRY_RUN=0

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --help|-h)
            echo "Usage: ./uninstall.sh [--dry-run]"
            exit 0
            ;;
    esac
done

if [ "$DRY_RUN" -eq 1 ]; then
    echo "Dry-run mode — no changes will be made"
fi

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "  [dry-run] $*"
    else
        eval "$@"
    fi
}

remove_file() {
    local f="$1"
    if [ -f "$f" ]; then
        run "rm '$f'"
        echo "  Removed $f"
    fi
}

remove_from_shell_config() {
    local file="$1"
    [ -f "$file" ] || return
    if grep -qF "$MARKER" "$file" 2>/dev/null; then
        if [ "$DRY_RUN" -eq 0 ]; then
            # Remove the marker line and the line immediately following it
            tmp=$(mktemp)
            awk -v marker="$MARKER" '
                $0 == marker { skip_next=1; next }
                skip_next    { skip_next=0; next }
                             { print }
            ' "$file" > "$tmp"
            mv "$tmp" "$file"
        fi
        echo "  Cleaned $file"
    fi
}

echo "Removing claude-env..."

# Remove shell function files
remove_file "$CCENV_DIR/ccenv.sh"
remove_file "$CCENV_DIR/cclaunch"

# Remove cclaunch from PATH
remove_file "$BIN_DIR/cclaunch"

# Remove fish functions
remove_file "$FISH_FUNCTIONS_DIR/ccenv.fish"

# Remove source lines from shell configs
remove_from_shell_config "$HOME/.bashrc"
remove_from_shell_config "$HOME/.bash_profile"
remove_from_shell_config "${ZDOTDIR:-$HOME}/.zshrc"

echo ""
echo "Done. Your credentials are preserved at $CCENV_DIR/credentials"
echo "To remove credentials too: rm -rf $CCENV_DIR"
