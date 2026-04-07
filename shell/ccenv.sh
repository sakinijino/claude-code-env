# ccenv.sh — Switch Claude Code API provider (bash/zsh)
# This file must be SOURCED, not executed directly.
# The installer appends: [ -f "$HOME/.config/ccenv/ccenv.sh" ] && . "$HOME/.config/ccenv/ccenv.sh"

_CCENV_CREDENTIALS="${CCENV_DIR:-$HOME/.config/ccenv}/credentials"

_ccenv_load_var() {
    grep -E "^${1}=" "$_CCENV_CREDENTIALS" 2>/dev/null | head -1 | cut -d= -f2-
}

_ccenv_list_providers() {
    grep -oE '^ANTHROPIC_BASE_URL_[A-Z0-9_]+' "$_CCENV_CREDENTIALS" 2>/dev/null \
        | sed 's/^ANTHROPIC_BASE_URL_//' \
        | tr '[:upper:]' '[:lower:]'
}

ccenv() {
    local provider="$1"

    if [ ! -f "$_CCENV_CREDENTIALS" ]; then
        echo "ccenv: credentials file not found at $_CCENV_CREDENTIALS" >&2
        echo "  Copy credentials.template to $_CCENV_CREDENTIALS and fill in your keys." >&2
        return 1
    fi

    local PROVIDER_UPPER
    PROVIDER_UPPER=$(echo "$provider" | tr '[:lower:]' '[:upper:]')

    case "$provider" in
        "")
            if [ -n "$ANTHROPIC_BASE_URL" ]; then
                echo "ANTHROPIC_BASE_URL: $ANTHROPIC_BASE_URL"
            else
                echo "ANTHROPIC_BASE_URL: (not set — using official Anthropic)"
            fi
            echo ""
            echo "Available providers:"
            echo "  claude        Official Anthropic (clears custom endpoint)"
            _ccenv_list_providers | while IFS= read -r p; do
                echo "  $p"
            done
            echo ""
            echo "Usage: ccenv <provider>          # set globally for current shell"
            echo "       cclaunch <provider> [...]  # session-only"
            ;;
        claude)
            unset ANTHROPIC_BASE_URL
            unset ANTHROPIC_AUTH_TOKEN
            unset ANTHROPIC_API_KEY
            echo "[global] Switched to Claude (official Anthropic)"
            ;;
        *)
            local base_url api_key
            base_url=$(_ccenv_load_var "ANTHROPIC_BASE_URL_${PROVIDER_UPPER}")
            api_key=$(_ccenv_load_var "ANTHROPIC_API_KEY_${PROVIDER_UPPER}")

            if [ -z "$base_url" ]; then
                echo "ccenv: unknown provider '$provider'" >&2
                echo "  Add ANTHROPIC_BASE_URL_${PROVIDER_UPPER} to $_CCENV_CREDENTIALS" >&2
                return 1
            fi

            export ANTHROPIC_BASE_URL="$base_url"
            export ANTHROPIC_AUTH_TOKEN="$api_key"
            export ANTHROPIC_API_KEY=""
            echo "[global] Switched to $provider ($base_url)"
            ;;
    esac
}

# Bash tab completion
if [ -n "$BASH_VERSION" ]; then
    _ccenv_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local providers
        providers="claude $(_ccenv_list_providers 2>/dev/null | tr '\n' ' ')"
        # shellcheck disable=SC2207
        COMPREPLY=($(compgen -W "$providers" -- "$cur"))
    }
    complete -F _ccenv_complete ccenv
    complete -F _ccenv_complete cclaunch
fi

# Zsh tab completion
if [ -n "$ZSH_VERSION" ]; then
    _ccenv_zsh_complete() {
        local -a providers
        providers=('claude:Official Anthropic')
        local p
        while IFS= read -r p; do
            [ -n "$p" ] && providers+=("$p")
        done < <(_ccenv_list_providers 2>/dev/null)
        _describe 'provider' providers
    }
    compdef _ccenv_zsh_complete ccenv
    compdef _ccenv_zsh_complete cclaunch
fi
