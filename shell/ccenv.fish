function ccenv --description "Switch Claude Code API provider (global)"
    set -l credentials_file (
        if set -q CCENV_DIR
            echo "$CCENV_DIR/credentials"
        else
            echo "$HOME/.config/ccenv/credentials"
        end
    )

    if not test -f "$credentials_file"
        echo "ccenv: credentials file not found at $credentials_file" >&2
        echo "  Copy credentials.template to $credentials_file and fill in your keys." >&2
        return 1
    end

    # Load a single value from the credentials file
    function _ccenv_load --no-scope-shadowing
        grep -E "^$argv[1]=" "$credentials_file" 2>/dev/null | head -1 | cut -d= -f2-
    end

    # List available providers from credentials file
    function _ccenv_providers --no-scope-shadowing
        grep -oE '^ANTHROPIC_BASE_URL_[A-Z0-9_]+' "$credentials_file" 2>/dev/null \
            | string replace 'ANTHROPIC_BASE_URL_' '' \
            | string lower
    end

    set -l provider $argv[1]

    switch $provider
        case ''
            if test -n "$ANTHROPIC_BASE_URL"
                echo "ANTHROPIC_BASE_URL: $ANTHROPIC_BASE_URL"
            else
                echo "ANTHROPIC_BASE_URL: (not set — using official Anthropic)"
            end
            echo ""
            echo "Available providers:"
            echo "  claude        Official Anthropic (clears custom endpoint)"
            for p in (_ccenv_providers)
                echo "  $p"
            end
            echo ""
            echo "Usage: ccenv <provider>          # set globally for current shell"
            echo "       cclaunch <provider> [...]  # session-only"
        case claude
            set -e ANTHROPIC_BASE_URL
            set -e ANTHROPIC_AUTH_TOKEN
            set -e ANTHROPIC_API_KEY
            echo "[global] Switched to Claude (official Anthropic)"
        case '*'
            set -l upper_provider (string upper $provider)
            set -l base_url (_ccenv_load "ANTHROPIC_BASE_URL_$upper_provider")
            set -l api_key (_ccenv_load "ANTHROPIC_API_KEY_$upper_provider")

            if test -z "$base_url"
                echo "ccenv: unknown provider '$provider'" >&2
                echo "  Add ANTHROPIC_BASE_URL_$upper_provider to $credentials_file" >&2
                return 1
            end

            set -gx ANTHROPIC_BASE_URL "$base_url"
            set -gx ANTHROPIC_AUTH_TOKEN "$api_key"
            set -gx ANTHROPIC_API_KEY ""
            echo "[global] Switched to $provider ($base_url)"
    end
end
